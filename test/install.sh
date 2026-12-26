#!/bin/bash
# Installs an ISO on a blank disk by clicking through the installer the way a person would (1920x1080, erase disk, user Luna).
#   test/install.sh start <vm> <iso> [--bios]    boots the ISO and starts the installation
#   test/install.sh wait <vm>                    waits up to 50 s for it to finish; run again while it says "running"
#   test/install.sh check <vm> [--bios] [--egpu]          restarts into the new system and checks it
set -e
cd "$(dirname "$0")/.."; what=$1; vm=$2; D=/opt/selenite/vm; V="python3 test/vm.py --name $vm"
case $what in
  start)
    rm -f $D/$vm.qcow2; $V up --iso "$3" --disk $D/$vm.qcow2 --res 1920x1080 "${@:4}"; $V wait-desktop; sleep 9
    $V click 753 386; until $V ssh 'pgrep -x calamares' >/dev/null; do sleep 1; done; sleep 4                      # Install Selenite
    for i in 1 2 3; do $V click 1321 828; sleep 2; done; sleep 1; $V click 644 280; sleep 2.5; $V click 1321 828; sleep 1.5   # to the disk page, Erase disk
    $V click 733 259; $V type "Luna"; $V click 733 448; $V type "moonrise1"; $V click 939 448; $V type "moonrise1"; sleep 1
    $V click 1321 828; sleep 2; $V shot /tmp/$vm-summary.png; $V click 1321 828; sleep 1.5; $V click 1066 565; sleep 2; $V shot /tmp/$vm-started.png ;;
  wait)
    for i in $(seq 14); do
      s=$($V ssh 'grep -E "Starting job|completion:|Installation failed" /root/.cache/calamares/session.log | tail -1 | cut -c24-140')
      case "$s" in *succeeded*) echo "installed"; exit 0;; *failed*) echo "FAILED: $s"; exit 1;; esac; sleep 3
    done; echo "running: $s" ;;
  check)
    $V ssh 'systemctl poweroff' || true; while pgrep -f "vm/$vm.qcow2" >/dev/null; do sleep 1; done
    $V up --disk $D/$vm.qcow2 --res 1920x1080 "${@:3}"; $V wait-ssh; sleep 8; $V shot /tmp/$vm-login.png
    $V ssh 'n=0; ok() { if eval "$2" >/dev/null 2>&1; then echo "PASS $1"; else echo "FAIL $1"; fi; }
      ok "no failed services" "[ -z \"\$(systemctl --failed --no-legend)\" ]"
      for m in / /home /var/log /var/cache /.snapshots; do ok "$m mounted" "[ \"\$(findmnt -no FSTYPE $m)\" = btrfs ]"; done
      ok "one restore point, Fresh install" "[ \$(snapper --csvout list --columns description | grep -c Fresh) = 1 ] && [ \$(snapper --csvout list | tail -n +2 | wc -l) -le 2 ]"
      ok "chosen formats exist" "! grep -q Missing /etc/locale.gen && locale -a | grep -q ar_SA"
      ok "installer removed" "! pacman -Q selenite-calamares"
      ok "live user removed" "! id liveuser"
      ok "no password-free sudo left" "! grep -rhs NOPASSWD /etc/sudoers /etc/sudoers.d | grep -qv ^#  && ! runuser -u luna -- sudo -n true"
      ok "root password locked" "passwd -S root | grep -qE \"^root (L|LK) \""
      ok "tidy boot menu" "! grep -q BootNext /boot/grub/grub.cfg && grep -q \"Restore points\" /boot/grub/grub.cfg"
      ok "NVIDIA driver kept, and built for this kernel" "pacman -Q nvidia-open nvidia-utils nvidia-prime && modinfo nvidia"
      ok "Thunderbolt tools" "pacman -Q bolt plasma-thunderbolt && modinfo thunderbolt && busctl call org.freedesktop.bolt /org/freedesktop/bolt org.freedesktop.DBus.Peer Ping"
      ok "Steam follows the chosen graphics card" "grep -q ^Exec=/usr/bin/selenite.steam /usr/share/applications/steam.desktop && ! grep -qE \"^Exec=/usr/bin/steam|DiscreteGpu=true|DefaultGPU=true\" /usr/share/applications/steam.desktop"
      ok "steady screen settings used at start" "grep -q i915.enable_psr=0 /proc/cmdline && grep -q thunderbolt.host_reset=0 /proc/cmdline"
      ok "built-in graphics only is in the boot menu" "grep -q \"built-in graphics only\" /boot/grub/grub.cfg"
      ok "log saver for the stick is gone" "! systemctl cat selenite-stick-log.service && [ ! -e /usr/local/lib/selenite/stick-log ]"
      ok "animations in place" "[ -f /usr/share/kwin/effects/selenite_motion/contents/code/main.js ] && grep -q selenite_motionEnabled=true /etc/xdg/kwinrc"
      ok "login screen is Selenite" "ps aux | grep -q [s]ddm-greeter"' ;;
esac
