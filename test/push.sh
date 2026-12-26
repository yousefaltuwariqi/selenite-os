#!/usr/bin/env bash
# Rebuild the desktop package and load it into a running test VM.   push.sh [vm-name] [--fresh]
cd "$(dirname "$0")/.."; N=${1:-live}; bash build/10-package.sh >/tmp/pkg.log 2>&1 || { tail /tmp/pkg.log; exit 1; }
V="python3 test/vm.py --name $N"; PORT=$(python3 -c "print(2222+sum(map(ord,'$N'))%500)")
scp -q -i /opt/selenite/vm/key -P $PORT -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null /opt/selenite/arch/repo/selenite-desktop-*.zst root@127.0.0.1:/tmp/
$V ssh 'pacman -U --noconfirm --overwrite "*" /tmp/selenite-desktop-*.zst 2>&1 | grep -iE "error|warning" | grep -v PackageKit; rm -f /tmp/selenite-desktop-*'
[ "$2" = --fresh ] && $V ssh 'U=$(id -nu 1000); rm -rf /home/$U/.config/{kglobalshortcutsrc,plasma*,kdedefaults,kdeglobals,kwinrc} /home/$U/.cache/{plasma*,ksvg*,icon-cache.kcache,ksplash*} /home/$U/.local/share/kactivitymanagerd; cp -rT /etc/skel/.config /home/$U/.config; chown -R 1000 /home/$U/.config'
$V ssh 'systemctl stop sddm; for i in $(seq 40); do loginctl list-sessions --no-legend | grep -q wayland || break; sleep .25; done; loginctl terminate-user 1000 2>/dev/null; sleep 1; systemctl start sddm'
