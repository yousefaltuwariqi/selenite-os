#!/usr/bin/env bash
# Builds the installer package into the local repo (/opt/selenite/arch/repo).
set -euo pipefail
. "$(dirname "$0")/lib.sh"
id=$(chr id -u builder 2>/dev/null || true)
[ -n "$id" ] || chr useradd -m builder
echo 'builder ALL=(ALL) NOPASSWD: ALL' > $A/etc/sudoers.d/builder
mkdir -p $A/repo $A/home/builder/calamares
cp "$(dirname "$0")/../pkg/calamares/PKGBUILD" $A/home/builder/calamares/
sed -i 's/^#\?MAKEFLAGS=.*/MAKEFLAGS="-j'"${JOBS:-14}"'"/' $A/etc/makepkg.conf
chr chown -R builder:builder /home/builder /repo
chr su builder -c 'cd ~/calamares && PKGDEST=/repo makepkg -sf --noconfirm'
ls -la $A/repo
