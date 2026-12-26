#!/usr/bin/env bash
# The boot menu for a stick made by copying files:   bash test/stick-menu.sh <where the ISO is mounted>   (ID = the stick's serial number)
set -euo pipefail
ID=${ID:-9067F68F}; u=$(cd "$1/boot" && ls *.uuid)
sed -E "s#archisosearchuuid=[^ ]+#archisosearchuuid=${ID:0:4}-${ID:4} archisosearchfilename=/boot/$u#" "$1/boot/grub/grub.cfg"
