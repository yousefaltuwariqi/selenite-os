#!/usr/bin/env python3
"""Drive a Selenite VM: boot it, look at it, click it, run commands in it.
  vm.py up [--iso X.iso] [--disk d.qcow2] [--time 2026-12-22T21:00:00] [--name live] [--bios] [--res 1920x1080] [--mem 6] [--egpu] [--usb stick.img]
  vm.py [--name N] shot out.png | key meta_l-e ... | type "text" | click x y [right|double] | move x y | ssh cmd... | user cmd... | wait-ssh | wait-desktop | down
  vm.py [--name N] plug [model] | unplug     (after up --egpu) connect or pull a second graphics card on an external port, as with an eGPU
"""
import base64, json, os, socket, subprocess, sys, time
D = "/opt/selenite/vm"; os.makedirs(D, exist_ok=True)
A = sys.argv[1:]; NAME = "live"
if "--name" in A: i = A.index("--name"); NAME = A[i + 1]; del A[i:i + 2]
PORT = 2222 + sum(map(ord, NAME)) % 500; Q = f"{D}/{NAME}.qmp"; KEY = f"{D}/key"
RESF = f"{D}/{NAME}.res"
def opt(n, d=None):
    if n in A: i = A.index(n); v = A[i + 1]; del A[i:i + 2]; return v
    return d
class Qmp:
    def __init__(s):
        s.s = socket.socket(socket.AF_UNIX); s.s.connect(Q); s.f = s.s.makefile("rw"); s.f.readline(); s("qmp_capabilities")
    def __call__(s, c, **a):
        s.f.write(json.dumps({"execute": c, "arguments": a}) + "\n"); s.f.flush()
        while True:
            r = json.loads(s.f.readline())
            if "return" in r: return r["return"]
            if "error" in r: raise SystemExit(r["error"]["desc"])
KM = {" ": "spc", "-": "minus", "=": "equal", ".": "dot", ",": "comma", "/": "slash", ";": "semicolon", "'": "apostrophe", "\n": "ret", "\\": "backslash", "[": "bracket_left", "]": "bracket_right", "`": "grave_accent"}
SH = dict(zip('!@#$%^&*()_+{}|:"<>?~', ["1", "2", "3", "4", "5", "6", "7", "8", "9", "0", "minus", "equal", "bracket_left", "bracket_right", "backslash", "semicolon", "apostrophe", "comma", "dot", "slash", "grave_accent"]))
def keys(q, combo): q("send-key", **{"keys": [{"type": "qcode", "data": k} for k in combo], "hold-time": 60}); time.sleep(.09)
def pos(q, x, y):
    w, h = map(int, open(RESF).read().split("x")); q("input-send-event", events=[{"type": "abs", "data": {"axis": "x", "value": int(x * 32767 / w)}}, {"type": "abs", "data": {"axis": "y", "value": int(y * 32767 / h)}}])
def btn(q, b, d): q("input-send-event", events=[{"type": "btn", "data": {"button": b, "down": d}}])
def ssh(*c, **k): return subprocess.run(["ssh", "-q", "-i", KEY, "-p", str(PORT), "-o", "StrictHostKeyChecking=no", "-o", "UserKnownHostsFile=/dev/null", "-o", "ConnectTimeout=4", "root@127.0.0.1", " ".join(c)], stdin=subprocess.DEVNULL, **k)
USER = 'U=$(id -nu 1000); runuser -u $U -- env HOME=/home/$U XDG_RUNTIME_DIR=/run/user/1000 DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1000/bus systemd-run --user --collect -q --wait --pipe -p WorkingDirectory=/home/$U sh -c '
q_ = lambda s: "'" + s.replace("'", "'\\''") + "'"
c = A.pop(0)
if c == "up":
    iso, disk, t, res, mem, vga = opt("--iso"), opt("--disk"), opt("--time", "2026-12-22T21:10:00"), opt("--res", "1920x1080"), opt("--mem", "6"), opt("--vga", "virtio"); usb = opt("--usb")
    if not os.path.exists(KEY): subprocess.run(["ssh-keygen", "-qt", "ed25519", "-N", "", "-f", KEY])
    b = lambda s: base64.b64encode(s.encode()).decode(); cred = lambda n, v: ["-smbios", f"type=11,value=io.systemd.credential.binary:{n}={b(v)}"]
    x, y = res.split("x"); open(RESF, "w").write(res)
    a = ["qemu-system-x86_64", "-name", NAME, "-machine", "q35,accel=kvm", "-cpu", "host", "-smp", "8", "-m", mem + "G", "-device", f"virtio-vga,xres={x},yres={y}", "-display", "none", "-device", "qemu-xhci", "-device", "usb-tablet", "-device", "virtio-rng-pci",
         "-netdev", f"user,id=n,hostfwd=tcp:127.0.0.1:{PORT}-:22", "-device", "virtio-net-pci,netdev=n", "-audiodev", "none,id=a", "-device", "intel-hda", "-device", "hda-duplex,audiodev=a", "-rtc", f"base={t}", "-qmp", f"unix:{Q},server,nowait", "-serial", f"file:{D}/{NAME}.serial", "-daemonize", "-pidfile", f"{D}/{NAME}.pid"]
    a += cred("ssh.authorized_keys.root", open(KEY + ".pub").read()) + cred("systemd.unit-dropin.multi-user.target~test", "[Unit]\nWants=sshd.service\n")
    if "--bios" not in A:
        v = f"{D}/{NAME}.vars.fd"
        if iso or not os.path.exists(v): subprocess.run(["cp", "/usr/share/OVMF/OVMF_VARS_4M.fd", v])
        a += ["-drive", "if=pflash,format=raw,readonly=on,file=/usr/share/OVMF/OVMF_CODE_4M.fd", "-drive", f"if=pflash,format=raw,file={v}"]
    if disk:
        if not os.path.exists(disk): subprocess.run(["qemu-img", "create", "-q", "-f", "qcow2", disk, "60G"])
        a += ["-drive", f"file={disk},if=none,id=d,discard=unmap,cache=unsafe", "-device", ("ide-hd" if "--bios" in A else "nvme,serial=sel") + ",drive=d,bootindex=" + ("2" if iso else "1")]   # this BIOS cannot start from NVMe
    if iso: a += ["-drive", f"file={iso},if=none,id=c,media=cdrom,readonly=on", "-device", "ide-cd,drive=c,bootindex=1"]
    if usb: a += ["-drive", f"file={usb},if=none,id=u,format=raw", "-device", "usb-storage,drive=u,bootindex=0,removable=on"]
    if "--egpu" in A:   # a port that the firmware marks as external, which is how the kernel knows a Thunderbolt port
        aml = f"{D}/egpu.aml"
        open(f"{D}/egpu.dsl", "w").write('DefinitionBlock ("", "SSDT", 2, "SELENE", "EGPU", 1) { External (\\_SB.PCI0.S80, DeviceObj) Scope (\\_SB.PCI0.S80) { Name (_DSD, Package () { ToUUID ("efcc06cc-73ac-4bc3-bff0-76143807c389"), Package () { Package () { "ExternalFacingPort", 1 }, Package () { "UID", 0 } } }) } }')
        subprocess.run(["cp", f"{D}/egpu.dsl", "/opt/selenite/arch/tmp/"], check=True); subprocess.run(["chroot", "/opt/selenite/arch", "iasl", "-p", "/tmp/egpu", "/tmp/egpu.dsl"], stdout=subprocess.DEVNULL, check=True); subprocess.run(["cp", "/opt/selenite/arch/tmp/egpu.aml", aml], check=True)
        a += ["-global", "ICH9-LPC.acpi-pci-hotplug-with-bridge-support=off", "-device", "pcie-root-port,id=tb,bus=pcie.0,addr=0x10,chassis=9,slot=9,mem-reserve=64M,pref64-reserve=1G", "-acpitable", f"file={aml}"]
    if os.path.exists(Q): os.unlink(Q)
    raise SystemExit(subprocess.run(a).returncode)
elif c == "shot": Qmp()("screendump", filename="/tmp/vmshot.png", format="png"); time.sleep(.25); subprocess.run(["cp", "/tmp/vmshot.png", A[0]])
elif c == "key": q = Qmp(); [keys(q, k.split("-")) for k in A]
elif c == "type":
    q = Qmp()
    for ch in A[0]: keys(q, ["shift", SH[ch]] if ch in SH else ["shift", ch.lower()] if ch.isupper() else [KM.get(ch, ch)])
elif c in ("click", "move"):
    q = Qmp(); pos(q, int(A[0]), int(A[1])); time.sleep(.15); k = A[2] if len(A) > 2 else "left"
    if c == "click":
        for _ in range(2 if k == "double" else 1): b = "right" if k == "right" else "left"; btn(q, b, True); time.sleep(.06); btn(q, b, False); time.sleep(.09)
elif c == "ssh": raise SystemExit(ssh(*A).returncode)
elif c == "user": raise SystemExit(ssh(USER + q_(" ".join(A))).returncode)
elif c in ("wait-ssh", "wait-desktop"):
    end = time.time() + 170; t0 = time.time()
    test = "true" if c == "wait-ssh" else "pgrep -x plasmashell >/dev/null && pgrep -x kwin_wayland >/dev/null"
    while time.time() < end:
        if ssh(test, stderr=subprocess.DEVNULL).returncode == 0: print(f"{c[5:]} ready after {time.time() - t0:.0f}s"); break
        time.sleep(2)
    else: raise SystemExit(f"timed out waiting for {c[5:]}")
elif c == "plug": Qmp()("device_add", driver=A[0] if A else "virtio-gpu-pci", id="egpu", bus="tb")
elif c == "unplug": Qmp()("device_del", id="egpu")
elif c == "down":
    try: Qmp()("quit")
    except Exception as e: print("already down", e)
