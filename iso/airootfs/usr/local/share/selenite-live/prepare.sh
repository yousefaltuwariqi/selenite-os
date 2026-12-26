#!/bin/bash
# Turns the copied live image into a normal system. Runs in the target before its initramfs is built.
set -x
rm -f /etc/mkinitcpio.conf.d/archiso.conf /etc/sddm.conf.d/live.conf /etc/polkit-1/rules.d/10-live.rules /etc/sudoers.d/live /etc/systemd/journald.conf.d/live.conf
rm -f /etc/systemd/system/multi-user.target.wants/pacman-init.service /etc/systemd/system/pacman-init.service /etc/systemd/system/etc-pacman.d-gnupg.mount
rm -f /usr/local/share/applications/selenite-install.desktop /usr/local/bin/selenite-install
rm -f /etc/systemd/system/ldconfig.service /etc/systemd/system/selenite-stick-log.service /etc/systemd/system/graphical.target.wants/selenite-stick-log.service; rm -rf /usr/local/lib/selenite
userdel -rf liveuser; groupdel liveuser 2>/dev/null
find /etc -name '*.pacnew' -delete
# graphics: NVIDIA's driver stays, so an external card works even if it was not connected during the installation.
# It only goes when this PC has an NVIDIA card too old for it (before GTX 16) and no newer one, because it would block the driver that card needs.
new=0; old=0
for d in $(lspci -n -d 10de: | awk '$2 ~ /^03/ {split($3, a, ":"); print a[2]}'); do if [ $((16#$d)) -ge $((16#1e00)) ]; then new=1; else old=1; fi; done
[ $old = 1 ] && [ $new = 0 ] && pacman -Rdd --noconfirm nvidia-open nvidia-utils lib32-nvidia-utils libva-nvidia-driver nvidia-prime egl-gbm egl-wayland egl-wayland2 egl-x11
case "$(systemd-detect-virt --vm)" in
  oracle) pacman -Rns --noconfirm qemu-guest-agent spice-vdagent ;;
  kvm|qemu) rm -f /etc/systemd/system/multi-user.target.wants/vboxservice.service; pacman -Rns --noconfirm virtualbox-guest-utils ;;
  *) rm -f /etc/systemd/system/multi-user.target.wants/vboxservice.service; pacman -Rns --noconfirm virtualbox-guest-utils qemu-guest-agent spice-vdagent ;;
esac
pacman -Rns --noconfirm mkinitcpio-archiso memtest86+ memtest86+-efi edk2-shell syslinux
cat > /etc/mkinitcpio.conf.d/selenite.conf <<'C'
HOOKS=(base udev plymouth autodetect microcode modconf kms keyboard keymap consolefont block filesystems fsck grub-btrfs-overlayfs)
C
cat > /etc/mkinitcpio.d/linux.preset <<'C'
ALL_kver="/boot/vmlinuz-linux"
PRESETS=('default')
default_image="/boot/initramfs-linux.img"
C
for k in /usr/lib/modules/*/pkgbase; do d=${k%/pkgbase}; b="/boot/vmlinuz-$(cat "$k")"; cp --sparse=never --reflink=never "$d/vmlinuz" "$b"; chmod 644 "$b"; done   # GRUB cannot read a Btrfs file that ends in a hole
install -m644 /usr/share/selenite/grub-default /etc/default/grub
sed -i -e 's/^#GRUB_BTRFS_SUBMENUNAME=.*/GRUB_BTRFS_SUBMENUNAME="Restore points"/' -e 's/^#GRUB_BTRFS_TITLE_FORMAT=.*/GRUB_BTRFS_TITLE_FORMAT=("date" "description")/' /etc/default/grub-btrfs/config
/usr/share/selenite/brand.sh
exit 0
