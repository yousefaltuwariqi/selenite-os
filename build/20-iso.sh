#!/usr/bin/env bash
# Assembles the archiso profile and builds the ISO. SQ_LEVEL=3 gives a quick test build.
set -euo pipefail
cd "$(dirname "$0")/.."; . build/lib.sh; enter_setup
P=$A/profile; W=/work; rm -rf $P $A$W; mkdir -p $P $A/out
RELENG=$A/usr/share/archiso/configs/releng
cp -r iso/airootfs iso/profiledef.sh iso/pacman.conf iso/grub $P/
cp -r $RELENG/syslinux $P/; for f in $P/syslinux/*.cfg; do sed -i -f iso/syslinux.sed $f; done
{ cat iso/packages.x86_64; echo selenite-desktop; echo selenite-calamares; } > $P/packages.x86_64
find $P -type f \( -name '*.cfg' -o -name '*.conf' -o -name '*.sh' -o -name '*.service' -o -name '*.mount' -o -name '*.desktop' -o -name '*.qml' -o -name '*.desc' -o -name '*.rules' -o -name packages.x86_64 -o -path '*/etc/*' -o -path '*/bin/*' -o -path '*/.config/*' \) -exec sed -i 's/\r$//' {} +
S=$A/home/builder/selenite-desktop/stage
mkdir -p $P/grub/themes; cp -r $S/usr/share/grub/themes/selenite $P/grub/themes/
python3 - "$S" "$P" <<'E'
import sys; from PIL import Image
S,P=sys.argv[1:]; b=Image.open(S+'/usr/share/grub/themes/selenite/background.png').resize((640,360),Image.LANCZOS); c=Image.new('RGB',(640,480),(9,15,19)); c.paste(b,(0,60)); c.save(P+'/syslinux/splash.png')
br=P+'/airootfs/etc/calamares/branding/selenite/'; Image.open(S+'/usr/share/selenite/logo.png').resize((256,256),Image.LANCZOS).save(br+'logo.png')
w=Image.open(S+'/usr/share/wallpapers/SeleniteNight/contents/images/3840x2160.jpg').crop((500,120,3700,1720)).resize((720,360),Image.LANCZOS); w.save(br+'welcome.png')
E
SY=$P/airootfs/etc/systemd/system; mkdir -p $SY
grep -vE '^#|^$' iso/services.txt | while read -r u t; do mkdir -p $SY/$t.wants; case $u in pacman-init*|selenite-stick-log*) l=/etc/systemd/system/$u;; *) l=/usr/lib/systemd/system/$u;; esac; ln -sf $l $SY/$t.wants/$u; done
ln -sf /usr/lib/systemd/system/sddm.service $SY/display-manager.service
ln -sf /usr/lib/systemd/system/graphical.target $SY/default.target
ln -sf /usr/lib/systemd/system/bluetooth.service $SY/dbus-org.bluez.service
ln -sf /dev/null $SY/ldconfig.service   # 12 s at every live boot for a cache the image already has
ln -sf /usr/lib/systemd/system/ModemManager.service $SY/dbus-org.freedesktop.ModemManager1.service
ln -sf /usr/share/zoneinfo/UTC $P/airootfs/etc/localtime
mkdir -p $P/airootfs/etc/flatpak/remotes.d; curl -fsSL --max-time 30 -o $P/airootfs/etc/flatpak/remotes.d/flathub.flatpakrepo https://dl.flathub.org/repo/flathub.flatpakrepo
find $P -type d -exec chmod 755 {} +; find $P -type f -exec chmod 644 {} +; chmod 755 $P/profiledef.sh
rm -f $A/out/*.iso
chr env SQ_LEVEL="${SQ_LEVEL:-15}" mkarchiso -v -w $W -o /out /profile
rm -rf $A$W; ls -la $A/out
