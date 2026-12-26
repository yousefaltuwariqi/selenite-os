#!/usr/bin/env bash
# Make a FAT32 stick image the way the real one is made, by copying the ISO's files:   bash test/stick.sh X.iso name
# Prints where the image is. The boot menu then looks for the stick by its own id instead of the ISO's.
set -euo pipefail
ID=${ID:-9067F68F}; R=/opt/selenite/arch/tmp/stick-$2.img; I=/opt/selenite/mnt/iso-$2; O=/opt/selenite/mnt/stick-$2
mkdir -p $I $O; truncate -s 6G $R; printf 'label: dos\nstart=2048, type=c, bootable\n' | sfdisk -q $R
chroot /opt/selenite/arch mkfs.vfat -F32 -i $ID -h 2048 --offset 2048 /tmp/stick-$2.img $((6 * 1024 * 1024 - 1024)) >/dev/null
mount -o ro,loop "$1" $I; mount -o loop,offset=1048576 $R $O
cp -r $I/. $O/; ID=$ID bash "$(dirname "$0")/stick-menu.sh" $I > $O/boot/grub/grub.cfg
umount $I $O; echo $R
