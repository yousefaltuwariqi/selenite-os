# Selenite OS 1.2 "New Moon"

A Linux system for playing games and everyday use. It works the way Windows does, and looks like nothing else.

Selenite is a mineral, like bazzite. It is clear enough that the Romans cut it into window panes, and it is named after the moon.

![The Selenite desktop](docs/desktop.jpg)

## What makes it its own

- **The Start button is tonight's moon.** It shows the real phase, worked out from the date. Press Win to open it.
- **Selenite Sky.** The wallpaper moves from day to dusk to night with your clock, with the moon in its real phase.
- **Eclipse (Win+G).** Turns off notifications, blur and file indexing, and asks for full performance. The desktop goes ember orange, and everything returns when you leave.
- **Rewind.** Every system update saves a restore point. If one goes wrong, go back from the Hub or from the boot menu. Files in Home aren't touched.
- **Selenite Hub.** One place for the look, game launchers, restore points, and "where did that go?" for people coming from Windows.
- **Quick by feel.** Windows spring open and pour into the taskbar, Start's tiles rise in a wave, and a shooting star crosses the night sky now and then. **Hub > Look > Motion** has Calm, Quick and Wild (windows bend as you drag them and shatter when closed). Eclipse turns the window effects off.
- **.exe files open with a double-click**, through Proton. The first one downloads Proton, so it takes a few minutes.

![Slow motion: a window pours into the taskbar, a window shatters in Wild, and the Start menu's icons rise in a wave](docs/motion.jpg)

The artwork, themes, icons for folders and system apps, Start menu, wallpaper, login screen and boot screen were made for Selenite. Underneath it is Arch Linux with KDE Plasma, so programs come from Arch's own servers and Flathub.

## Try it

The ready-made `.iso` is too big for Git, so it isn't in this repository. Make it with [Build it yourself](#build-it-yourself) below.

### In a virtual machine (safest)

With VirtualBox installed, right-click `Try in VirtualBox.ps1` and choose **Run with PowerShell**. It makes a new virtual machine called "Selenite" from the `.iso` beside it and starts it. Nothing else on the PC is touched.

### On a real PC

1. Write `selenite-1.2-x86_64.iso` to a USB stick of 8 GB or more with [Rufus](https://rufus.ie) (choose **DD image** if it asks) or [balenaEtcher](https://etcher.balena.io). **This erases the stick.**
2. Turn **Secure Boot** off in the PC's firmware settings. Selenite isn't signed for it.
   If your Windows drive uses BitLocker or device encryption, save its recovery key first: Windows can ask for it after this change.
3. Start the PC from the stick. Selenite runs from it without changing anything on the PC.
   Everything is kept in memory until you restart, so Steam needs a PC with at least 16 GB while you try it this way.
4. To keep it, open **Install Selenite**. **Erase disk** removes everything on that disk, Windows included. To keep Windows, install to a second disk or use manual partitioning, and back up first either way.

Needs a 64-bit PC, 4 GB of memory (8 is better) and 30 GB of disk.

## External graphics cards (eGPU)

1. Connect the eGPU and turn it on, ideally before starting the PC.
2. If it uses Thunderbolt or USB4, your PC may want you to approve it once: **System Settings > Thunderbolt**. The Hub tells you when one is waiting. OCuLink needs no approval, but has to be connected before the PC is turned on.
3. That's all. Games use the external card by themselves. To use another one, open **Selenite Hub > Play > Graphics card for games**, then close and reopen Steam.

![Choosing the graphics card in the Hub](docs/egpu.jpg)

- This covers Steam, Heroic, Lutris, RetroArch and .exe files. For anything else, type `selenite gpu run` and then the program's command. `selenite gpu` lists your cards.
- **Plug your monitor into the PC, not into the eGPU.** Games still run on the eGPU. A fast screen on the eGPU itself sends more through the cable than it can carry steadily, and people with RTX 50 cards report black screens and freezes from it. If you do plug one in there, Selenite starts it at a refresh rate the cable can hold. You can change that in Display settings.
- The desktop and Steam's own window stay on the PC's own graphics. Games go to the better card. Older games that use OpenGL need `selenite-play %command%` in their launch options in Steam.
- External NVIDIA cards are held in their fast state so they don't drop off the cable. That costs roughly 20 to 30 watts at idle. To turn it off: `sudo systemctl mask selenite-egpu.service`.
- **If the screen stays black with the eGPU connected,** choose **built-in graphics only** in the boot menu.
- Close your games before unplugging it. Shutting the PC down first is safest.
- NVIDIA needs a GTX 16 series card or newer. If your PC also has an older NVIDIA card inside, connect the eGPU before installing Selenite, or the installer removes the driver.
- 1.2 has settings that people with the same kind of card found to help. They haven't been tested on a real eGPU by us.

## Shortcuts

| Keys | What it does |
|---|---|
| Win | Start menu; type to search |
| Win+G | Eclipse on or off |
| Win+E | Files |
| Win+I | Settings |
| Win+L | Lock |
| Win+V | Clipboard history |
| Win+Shift+S | Snip part of the screen |
| Win+arrows | Snap windows |
| Ctrl+Shift+Esc | System Monitor |

In a terminal, `selenite help` lists what the `selenite` command can do.

## If something goes wrong

- **Steam doesn't open:** right-click it in the Start menu and choose **Open without graphics acceleration**. Games aren't affected.
- **From the stick:** error messages of the desktop, the graphics cards and Steam are saved by themselves in the folder `selenite-logs` on the stick. They stay there, nothing is sent anywhere. This works when the stick was made by copying the files to a FAT32 stick, not with DD image. To turn it off, put an empty file called `no-logs` on the stick.
- **Installed:** open **Hub > About > Save a report**, or type `selenite report`.

## Good to know

- **Tested in virtual machines only** by us, not on real hardware. TESTED.md says exactly what was checked. Graphics drivers, Wi-Fi, sleep and controllers depend on your PC, so try it from the stick first.
- **NVIDIA:** the driver is included for GTX 16 series and newer. Older cards use the open driver, which is slower in games.
- **Some online games won't run.** Anti-cheat in games such as Valorant, Fortnite and recent Call of Duty blocks Linux.
- **No disk encryption option** in the installer yet.
- **Updates:** Arch updates everything else, but Selenite's own parts have no update server. A newer version means a new build.

## Build it yourself

Needs WSL or Linux, run as root from this folder:

```bash
bash build/00-host-setup.sh    # tools on the host
bash build/01-arch-root.sh     # a clean Arch to build in, at /opt/selenite
bash build/02-calamares.sh     # the installer
bash build/10-package.sh       # the Selenite desktop package
bash build/20-iso.sh           # the ISO
```

| Folder | What's in it |
|---|---|
| `desktop/` | Everything that makes it Selenite: Start menu, wallpaper, Hub, themes, commands |
| `art/` | The renderer that made the scenes, and the scripts that draw icons and themes |
| `iso/` | What the live USB has on top, and the installer's settings |
| `pkg/` | Package recipes |
| `test/` | Scripts that run and test it in a virtual machine |

## Credits

[Arch Linux](https://archlinux.org), [KDE Plasma](https://kde.org), [Calamares](https://calamares.codeberg.page), Valve's Proton and the [umu launcher](https://github.com/Open-Wine-Components/umu-launcher). App icons by [Papirus](https://github.com/PapirusDevelopmentTeam/papirus-icon-theme). Moon imagery: NASA's Scientific Visualization Studio. Typeface: Figtree by Erik Kennedy (OFL). The Start menu includes code from KDE's own launcher (GPL).

Selenite's code is GPL-2.0-or-later and its artwork CC BY-SA 4.0. It isn't connected to Microsoft, Bazzite, Valve, KDE or Arch Linux.
