#!/usr/bin/env python3
"""Check how Selenite picks a graphics card, using made-up PCs.   python3 test/gpu.py"""
import importlib.machinery, importlib.util, json, os, sys, tempfile
from pathlib import Path

T = Path(tempfile.mkdtemp()); os.environ["XDG_STATE_HOME"] = str(T / "state"); os.environ["XDG_DATA_HOME"] = str(T / "data")
sys.dont_write_bytecode = True
L = importlib.machinery.SourceFileLoader("sel", str(Path(__file__).resolve().parent.parent / "desktop/usr/bin/selenite"))
S = importlib.util.module_from_spec(importlib.util.spec_from_loader("sel", L)); L.exec_module(S)
S.gpu_name = lambda slot, vendor: f"{S.BRAND.get(vendor, vendor)}@{slot}"
bad = 0

def pc(name, cards, bridges=(), docks=(), others=()):
    """cards: (path of slots below the root, vendor, device, driver, boot, removable)"""
    S.SYS = T / name; S.GPU.unlink(missing_ok=True); links = S.SYS / "bus/pci/devices"; links.mkdir(parents=True); tb = S.SYS / "bus/thunderbolt/devices"; tb.mkdir(parents=True)
    def dev(path, vendor, device, cls, driver="", boot=None, removable=None):
        d = S.SYS / "devices/pci0000:00" / "/".join("0000:" + p for p in path.split("/")); d.mkdir(parents=True, exist_ok=True)
        for f, v in {"vendor": "0x" + vendor, "device": "0x" + device, "class": cls, "boot_vga": boot, "removable": removable}.items():
            if v is not None: (d / f).write_text(str(v) + "\n")
        if driver: (S.SYS / "drv" / driver).mkdir(parents=True, exist_ok=True); (d / "driver").symlink_to(S.SYS / "drv" / driver)
        (links / d.name).symlink_to(d)
    for b in bridges: dev(b[0], b[1], "0001", "0x060400", removable=b[2] if len(b) > 2 else None)
    for o in others: dev(o[0], o[1], "0002", "0x040300")
    for p, v, i, drv, boot, rem in cards: dev(p, v, i, "0x030000", drv, boot, rem)
    for n, ok, label in docks: (tb / n).mkdir(); (tb / n / "authorized").write_text(ok); (tb / n / "device_name").write_text(label)

def want(label, kinds, pick, env, choose=None):
    global bad
    cards = S.gpus()
    if choose is not None: S.STATE.mkdir(parents=True, exist_ok=True); S.GPU.write_text(json.dumps(choose))
    c, _ = S.gpu_pick(cards); e = S.gpu_env(cards); got = ([x["kind"] for x in cards], cards.index(c) if c else None, e)
    ok = got == (kinds, pick, env); bad += not ok
    print("PASS" if ok else "FAIL", label); ok or print("   wanted", (kinds, pick, env), "\n   got   ", got)

NV = lambda i: {"__NV_PRIME_RENDER_OFFLOAD": "1", "__GLX_VENDOR_LIBRARY_NAME": "nvidia", "__VK_LAYER_NV_optimus": "NVIDIA_only", "MESA_VK_DEVICE_SELECT": f"10de:{i}"}
MESA = lambda slot, i: {"DRI_PRIME": f"pci-0000_{slot}", "__GLX_VENDOR_LIBRARY_NAME": "mesa", "MESA_VK_DEVICE_SELECT": i}
INTEL = ("00:02.0", "8086", "a7a0", "i915", 1, None)
TB = [("00:07.0", "8086"), ("00:07.0/03:00.0", "8086", "removable"), ("00:07.0/03:00.0/04:01.0", "8086", "removable")]; UNDER = "00:07.0/03:00.0/04:01.0/"

pc("laptop", [INTEL]); want("one built-in card: nothing to change", ["builtin"], 0, {})
pc("nv-egpu", [INTEL, (UNDER + "05:00.0", "10de", "2684", "nvidia", 0, "removable")], TB, [("0-1", "1", "Razer Core X")])
want("Intel laptop + NVIDIA eGPU: games go to the eGPU", ["builtin", "external"], 1, NV("2684"))
want("the same, but the user picked the built-in card", ["builtin", "external"], 0, MESA("00_02_0", "8086:a7a0"), {"id": "8086:a7a0", "slot": "0000:00:02.0"})
want("the picked card is unplugged: back to automatic", ["builtin", "external"], 1, NV("2684"), {"id": "1002:7550", "slot": "0000:09:00.0"})
pc("amd-egpu", [INTEL, (UNDER + "05:00.0", "1002", "7550", "amdgpu", 0, "removable")], TB, [("0-1", "1", "Sonnet")])
want("Intel laptop + AMD eGPU", ["builtin", "external"], 1, MESA("05_00_0", "1002:7550"))
pc("forgetful", [INTEL, (UNDER + "05:00.0", "1002", "7550", "amdgpu", 0, None)], [b[:2] for b in TB], [("0-1", "1", "Sonnet")])
want("firmware doesn't mark the port: still found through the dock", ["builtin", "external"], 1, MESA("05_00_0", "1002:7550"))
pc("handheld", [("00:08.1/c4:00.0", "1002", "150e", "amdgpu", 1, None), (UNDER + "05:00.0", "10de", "2704", "nvidia", 0, "removable")], TB + [("00:08.1", "1022")], [("0-1", "1", "Dock")], [("00:08.1/c4:00.2", "1022")])
want("AMD handheld + NVIDIA eGPU", ["builtin", "external"], 1, NV("2704")) if [x["slot"] for x in S.gpus()][0].endswith("c4:00.0") else want("AMD handheld + NVIDIA eGPU", ["external", "builtin"], 0, NV("2704"))
pc("oculink", [("00:08.1/c4:00.0", "1002", "150e", "amdgpu", 1, None), ("00:01.1/01:00.0", "1002", "7550", "amdgpu", 0, None)], [("00:01.1", "1022"), ("00:08.1", "1022")], (), [("00:08.1/c4:00.2", "1022")])
want("AMD handheld + OCuLink card", ["dedicated", "builtin"], 0, MESA("01_00_0", "1002:7550"))
pc("three", [INTEL, ("00:01.0/01:00.0", "10de", "28a0", "nvidia", 0, None), (UNDER + "05:00.0", "1002", "7550", "amdgpu", 0, "removable")], TB + [("00:01.0", "8086")], [("0-1", "1", "Dock")])
want("gaming laptop with its own NVIDIA card + AMD eGPU", ["builtin", "dedicated", "external"], 2, MESA("05_00_0", "1002:7550"))
pc("desktop", [("00:01.0/01:00.0", "10de", "2684", "nvidia", 1, None), ("00:02.0", "8086", "a780", "i915", 0, None)], [("00:01.0", "8086")])
want("desktop PC with its screen on the big card: nothing to change", ["builtin", "dedicated"], 1, {})
pc("arc", [("00:01.0/01:00.0/02:01.0/03:00.0", "8086", "e20b", "xe", 1, None)], [("00:01.0", "8086"), ("00:01.0/01:00.0", "8086"), ("00:01.0/01:00.0/02:01.0", "8086")], [("0-1", "1", "USB dock")])
want("Intel Arc desktop with a plain dock: the card is not called external", ["dedicated"], 0, {})
pc("nodriver", [INTEL, (UNDER + "05:00.0", "10de", "1b80", "", 0, "removable")], TB, [("0-1", "1", "Dock")])
want("eGPU too old for the driver: games stay on the built-in card", ["builtin", "external"], 0, {})
pc("none", []); want("no card at all", [], None, {})
pc("waiting", [INTEL], (), [("0-0", "1", "this PC"), ("0-1", "0", "Razer Core X")])
import contextlib, io
def text(*a):
    b = io.StringIO()
    with contextlib.redirect_stdout(b): S.gpu(list(a))
    return b.getvalue()
ok = json.loads(text("--json"))["waiting"] == ["Razer Core X"] and "not approved yet" in text(); bad += not ok; print("PASS" if ok else "FAIL", "an unapproved dock is reported")

ex = T / "data/flatpak/exports/share/applications"; ex.mkdir(parents=True); f = ex / "org.libretro.RetroArch.desktop"; d = T / "data/applications/org.libretro.RetroArch.desktop"
f.write_text("[Desktop Entry]\nName=RetroArch\nExec=/usr/bin/flatpak run org.libretro.RetroArch\nDBusActivatable=true\n"); S.gpu_link(); one = d.read_text(); S.gpu_link()
ok = "Exec=/usr/bin/selenite gpu run /usr/bin/flatpak run org.libretro.RetroArch" in one and d.read_text() == one and "DBus" not in one
f.unlink(); S.gpu_link(); ok = ok and not d.exists(); d.write_text("[Desktop Entry]\nName=Mine\n"); S.gpu_link(); ok = ok and "Mine" in d.read_text()
bad += not ok; print("PASS" if ok else "FAIL", "Start menu entries follow the card, are removed with the app, and never replace the user's own")

# game stores: only Vulkan is steered, and the store's own window is left alone
def same(label, got, wanted):
    global bad
    ok = got == wanted; bad += not ok; print("PASS" if ok else "FAIL", label); ok or print("   wanted", wanted, "\n   got   ", got)
BUS = TB + [("00:01.0", "8086")]
pc("s1", [INTEL, (UNDER + "05:00.0", "10de", "2c05", "nvidia", 0, "removable")], TB, [("0-1", "1", "Dock")])
same("Steam with an RTX 5070 Ti eGPU: games get only that card, its window stays put", S.store_env(), {"MESA_VK_DEVICE_SELECT": "10de:2c05!"})
same("  and settings that would move the window are dropped", S.with_gpu({"HOME": "/h", "__GLX_VENDOR_LIBRARY_NAME": "nvidia", "__NV_PRIME_RENDER_OFFLOAD": "1"}, S.store_env), {"HOME": "/h", "MESA_VK_DEVICE_SELECT": "10de:2c05!"})
pc("s2", [INTEL]); same("Steam on a PC with one card: nothing set", S.store_env(), {})
# the better card is the one with more memory
two = [INTEL, ("00:01.0/01:00.0", "10de", "28a0", "nvidia", 0, None), (UNDER + "05:00.0", "10de", "2c05", "nvidia", 0, "removable")]
for n, mem, pick in (("RTX 5070 Ti eGPU over a laptop's RTX 4060", {"0000:01:00.0": 8188, "0000:05:00.0": 16303}, "0000:05:00.0"), ("a laptop's own 16 GB card over an old 6 GB eGPU", {"0000:01:00.0": 16303, "0000:05:00.0": 6144}, "0000:01:00.0")):
    pc("m" + pick[5:7], two, BUS, [("0-1", "1", "Dock")]); S.gpu_memory = lambda c, mem=mem: mem.get(c["slot"], 0); same("better card: " + n, S.gpu_pick(S.gpus())[0]["slot"], pick)
# screens on the external card
def con(card, name, status): d = S.SYS / "devices/pci0000:00" / card / "drm" / name.split("-")[0] / name; d.mkdir(parents=True, exist_ok=True); (d / "status").write_text(status + "\n"); (S.SYS / "class/drm").mkdir(parents=True, exist_ok=True); (S.SYS / "class/drm" / name).symlink_to(d)
pc("scr", [INTEL, (UNDER + "05:00.0", "10de", "2c05", "nvidia", 0, "removable")], TB, [("0-1", "1", "Dock")]); X = "/".join("0000:" + p for p in (UNDER + "05:00.0").split("/"))
con("0000:00:02.0", "card1-eDP-1", "connected"); con("0000:00:02.0", "card1-DP-2", "connected"); con(X, "card0-DP-1", "connected"); con(X, "card0-DP-2", "connected"); con(X, "card0-HDMI-A-1", "disconnected")
same("only the screen on the external card is looked at", S.cable_screens(), {"DP-1"})
scr = lambda now, *m: {"currentModeId": str(now), "modes": [{"id": str(i), "size": {"width": w, "height": h}, "refreshRate": r} for i, (w, h, r) in enumerate(m)]}
rate = lambda o: round((S.calmer(o) or {"refreshRate": 0})["refreshRate"])
same("1440p at 239 Hz is lowered", rate(scr(2, (2560, 1440, 59.95), (2560, 1440, 120.0), (2560, 1440, 239.97), (1920, 1080, 239.76))), 60)
same("1080p at 144 Hz is fine", rate(scr(1, (1920, 1080, 60), (1920, 1080, 144))), 0)
same("4K at 120 Hz goes to its lowest rate", rate(scr(2, (3840, 2160, 30), (3840, 2160, 60), (3840, 2160, 120))), 30)
sys.exit(bool(bad))
