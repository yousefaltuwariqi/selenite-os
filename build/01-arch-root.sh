#!/usr/bin/env bash
set -euo pipefail
. "$(dirname "$0")/lib.sh"
until [ -x $A/bin/pacman ]; do sleep 2; done
cat > $A/etc/pacman.d/mirrorlist <<'M'
Server = https://geo.mirror.pkgbuild.com/$repo/os/$arch
Server = https://fastly.mirror.pkgbuild.com/$repo/os/$arch
M
sed -i 's/^#\?ParallelDownloads.*/ParallelDownloads = 12/; s/^CheckSpace/#CheckSpace/' $A/etc/pacman.conf
grep -q '^\[multilib\]' $A/etc/pacman.conf || printf '\n[multilib]\nInclude = /etc/pacman.d/mirrorlist\n' >> $A/etc/pacman.conf
[ -d $A/etc/pacman.d/gnupg/private-keys-v1.d ] || { chr pacman-key --init; chr pacman-key --populate archlinux; }
chr pacman -Syu --noconfirm --needed archiso base-devel git rsync >/dev/null
pkgs="linux plasma-desktop sddm calamares kpmcore nvidia-open nvidia-utils steam gamescope mangohud gamemode lutris grub-btrfs snapper snap-pac firefox pyside6 kirigami aurorae plymouth inter-font ckbcomp umu-launcher bazaar limine wine power-profiles-daemon qt6-shadertools yaml-cpp libpwquality boost archinstall"
for p in $pkgs; do
  v=$({ chr pacman -Si $p 2>/dev/null || true; } | sed -n "s/^Version *: //p" | head -1); printf '%-28s %s\n' $p "${v:--}"; done
