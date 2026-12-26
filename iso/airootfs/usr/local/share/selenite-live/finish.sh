#!/bin/bash
# Last step inside the new system: package keys, restore points, first snapshot.
set -x
# better a failed install than one that cannot log in: every Btrfs volume must be in fstab
if [ "$(findmnt -no FSTYPE /)" = btrfs ]; then for v in @ @home @cache @log @snapshots; do grep -q "subvol=/$v[, ]" /etc/fstab || { echo "fstab has no $v"; exit 1; }; done; fi
pacman-key --init; pacman-key --populate archlinux
pacman -Rns --noconfirm selenite-calamares   # before restore points are on, so the list starts clean
if [ "$(findmnt -no FSTYPE /)" = btrfs ]; then
  install -Dm640 /usr/share/selenite/snapper-root /etc/snapper/configs/root
  printf 'SNAPPER_CONFIGS="root"\n' > /etc/conf.d/snapper
  chmod 750 /.snapshots; chown :wheel /.snapshots
  systemctl enable snapper-cleanup.timer grub-btrfsd.service
fi
rm -rf /etc/calamares /usr/local/share/selenite-live
exit 0
