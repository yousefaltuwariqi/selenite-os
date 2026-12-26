# What was tested

Checked on 22 December 2026, in virtual machines only. The machines were QEMU (UEFI and old-style BIOS) and VirtualBox 7.2 on Windows 11.

Most checks ran on 1.0 and the builds before it. Version 1.1 added external graphics cards. Version 1.2 fixes problems seen on a real laptop, and adds animations. The last two sections say what was repeated on the final 1.1 and 1.2 ISOs.

## Works

**Starting from the ISO**
- Starts to the desktop on UEFI, on BIOS, and in VirtualBox with 3D acceleration.
- Start menu, search, All apps, power menu, and every page of the Hub.
- Eclipse on and off, from the terminal and with Win+G.
- Night, day and automatic looks, accent colours, taskbar in the middle or on the left, and the sky at night, dusk and day.

**Installing**
- "Erase disk" on a blank disk, on UEFI and on BIOS. It takes 2 to 5 minutes in a virtual machine.
- The new system starts with no failed services and one "Fresh install" restore point.
- Time zone and regional formats follow the choice made in the installer (checked with Riyadh and Arabic).

**Using the installed system**
- Login, wrong password, lock and unlock.
- Win+E, Win+G, Win+I, Win+L, Win+V, Win+Shift+S, Ctrl+Shift+Esc, and snapping a window with Win+Left.
- "Check for updates" in the Hub, and reinstalling the kernel followed by a restart.
- **Rewind:** saved a restore point in the Hub, then deleted the kernel and the calculator and damaged the computer name. "Go back" and a restart brought all three back, and a document edited after the restore point kept its changes.
- Starting an older restore point from the boot menu, as far as the login screen.
- **.exe files:** a small Windows test program ran through Proton, download included.
- Installing an app from Flathub in the Hub (ProtonPlus).

**External graphics cards (eGPU), new in 1.1**

There was no real eGPU to test with. These checks used a virtual PC with a port that the kernel treats as external, and simple virtual cards without 3D.
- A second card plugged in while the desktop was running: the Hub showed it within seconds as "External" and chose it for games. The desktop extended onto the card's own screen.
- Pulling it out while the desktop was running: the desktop carried on, and games went back to the built-in card.
- Choosing a card by clicking, going back to automatic, and the choice being remembered after unplugging and plugging in again.
- A Thunderbolt dock waiting for approval (a made-up one) is shown in the Hub, and "Approve" opens the Thunderbolt settings.
- The choice of card in made-up situations, such as an Intel laptop with an NVIDIA or AMD eGPU, a handheld with OCuLink, and a gaming laptop with its own card (`test/gpu.py`).
- When the installer keeps or removes the NVIDIA driver, in 6 made-up situations (`test/nvidia-rule.sh`).

**New in 1.2**
- **Steam:** on a PC with the NVIDIA driver but no NVIDIA card, 1.1's settings closed Steam after about a second. With 1.2's, its sign-in window opens. Checked from the taskbar icon on a copy of the USB stick, first download included, and also in "without graphics acceleration" mode.
- Steam's message when there isn't enough space to set itself up (a PC with 6 GB of memory, started from the stick).
- **Animations,** filmed in slow motion: windows springing open and pouring into the taskbar, the Start menu's icons, a shooting star, and "Wild" shattering a closed window. The virtual PCs have no 3D, so KDE had to be told to animate anyway. How smooth they look on a real card was not measured.
- Calm, Quick and Wild switch the right effects on and off at once, and Eclipse turns them all off and back on.
- **Steady eGPU settings:** plugging in a second card wrote the driver settings and kept its port awake. The test card was made to look like an NVIDIA one. What the settings do for a real NVIDIA card was only checked against a made-up one (`test/egpu-steady.sh`).
- **Slower start for fast screens on an eGPU,** in made-up situations (`test/gpu.py`).
- **Log saver:** messages, graphics details and Steam's log appear in `selenite-logs` on the stick, with no network addresses in them.

## Not tested

- **Whether 1.2 cures the black screens and ghosting.** They were reported on a real laptop with an RTX 5070 Ti eGPU, and can't be reproduced in a virtual machine. The fixes follow what owners of similar hardware reported to help.
- **Real hardware of any kind:** Wi-Fi, Bluetooth, sleep, laptops, touchpads, controllers, printers.
- **A real eGPU:** approving it over Thunderbolt, a game actually drawing on it, its speed, and unplugging it with real drivers.
- **NVIDIA, AMD and Intel graphics drivers** on a real card.
- **Real games**, Steam sign-in, and the full-screen Steam session.
- Whether Eclipse makes games faster. The virtual machine had no performance profile to switch to.
- Installing beside Windows, or with manual partitioning.
- Windows programs larger than the small test one.

## Repeated on the final 1.1 ISO

- Starts to the desktop on UEFI.
- A full "Erase disk" installation with no NVIDIA card connected, a restart and a login, with nothing repaired by hand.
- All 17 checks in `test/install.sh`: no failed services, every disk volume mounted, one restore point, the chosen formats present, the installer and the live user gone, no admin rights without a password, root locked, a tidy boot menu, the NVIDIA driver still there, the Thunderbolt tools working, and Steam following the chosen card.
- On that installed system: plugging in a second card, pulling it out, and starting the PC with it connected.

**Starting from a USB stick (corrected on 22 December 2026).** The first 1.1 ISO, and 1.0, copied themselves into memory when started from a USB stick on a PC with about 6 GB of memory or more. The installer then couldn't find the system files. Earlier tests missed this because they used a virtual CD. Both start menus now keep the stick in use, and nothing else in the ISO changed.
- The corrected ISO starts as a virtual USB stick on UEFI and on BIOS.
- Selenite's files copied onto a FAT32 stick (UEFI only): a full installation from a virtual one, a restart, and all 17 checks.
- The first start on a real laptop came later the same day. The problems found there led to 1.2.

The other checks were not repeated on 1.1. That includes BIOS, VirtualBox, Rewind, .exe files and Flathub. They passed on 1.0 or the builds just before it, and only the graphics card parts and the version number were changed since.

## Repeated on the final 1.2 ISO

- Starts to the desktop on UEFI from a copy of the FAT32 stick, and on BIOS from a virtual CD, with no failed services.
- Steam opened from the taskbar on a copy of the stick (14 GB of memory): it set itself up in about two minutes and opened its window.
- "Built-in graphics only", from the stick and on the installed system: the NVIDIA driver stays out.
- A full "Erase disk" installation, a restart and a login, with nothing repaired by hand, and all 21 checks in `test/install.sh`.

Not repeated on 1.2: VirtualBox, Rewind, .exe files and Flathub.
