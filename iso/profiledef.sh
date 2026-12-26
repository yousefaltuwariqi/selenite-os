#!/usr/bin/env bash
# shellcheck disable=SC2034
iso_name="selenite"
iso_label="SELENITE_12"
iso_publisher="Selenite OS"
iso_application="Selenite OS live and installer"
iso_version="1.2"
install_dir="arch"
bootmodes=('bios.syslinux' 'uefi.grub')
pacman_conf="pacman.conf"
airootfs_image_type="squashfs"
airootfs_image_tool_options=('-comp' 'zstd' '-Xcompression-level' "${SQ_LEVEL:-15}" '-b' '1M')
file_permissions=(
  ["/etc/shadow"]="0:0:400"
  ["/etc/gshadow"]="0:0:400"
  ["/etc/sudoers.d/live"]="0:0:440"
  ["/root"]="0:0:750"
  ["/usr/local/bin/selenite-install"]="0:0:755"
  ["/usr/local/share/selenite-live/prepare.sh"]="0:0:755"
  ["/usr/local/share/selenite-live/finish.sh"]="0:0:755"
  ["/usr/local/lib/selenite/stick-log"]="0:0:755"
  ["/home/liveuser/"]="1000:1000:755"
  ["/home/liveuser/Desktop/install.desktop"]="1000:1000:755"
)
