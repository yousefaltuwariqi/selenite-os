#!/usr/bin/env bash
# Prepares the WSL/Ubuntu host: test tools + a self-contained Arch build root.
# Nothing here touches Windows; the build root lives in /opt/selenite.
set -euo pipefail
export DEBIAN_FRONTEND=noninteractive
apt-get update -qq
apt-get install -y -qq --no-install-recommends \
  curl zstd xz-utils gpg rsync xorriso \
  qemu-system-x86 qemu-utils ovmf qemu-system-gui \
  python3 python3-numpy python3-pil librsvg2-bin >/dev/null
W=/opt/selenite; mkdir -p $W; cd $W
if [ ! -x $W/arch/bin/pacman ]; then
  M=https://geo.mirror.pkgbuild.com/iso/latest
  curl -fsSLO $M/archlinux-bootstrap-x86_64.tar.zst
  curl -fsSL $M/sha256sums.txt | grep 'archlinux-bootstrap-x86_64.tar.zst$' | sha256sum -c -
  mkdir -p x && tar --zstd --numeric-owner -xpf archlinux-bootstrap-x86_64.tar.zst -C x
  mv x/root.x86_64 arch && rmdir x 2>/dev/null || rm -rf x
  rm -f archlinux-bootstrap-x86_64.tar.zst
fi
echo "HOST READY"
qemu-system-x86_64 --version | head -1
ls /usr/share/OVMF | head
