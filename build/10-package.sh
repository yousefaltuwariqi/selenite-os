#!/usr/bin/env bash
# Stages the desktop tree, generates art and themes, and builds selenite-desktop into the local repo.
set -euo pipefail
cd "$(dirname "$0")/.."; . build/lib.sh; enter_setup
B=$A/home/builder/selenite-desktop; S=$B/stage; rm -rf $B; mkdir -p $S
cp -r desktop/. $S/; find $S -name __pycache__ -prune -exec rm -rf {} +
( python3 art/src/assets.py $S ) & ( python3 art/src/theme.py $S ) & wait
install -Dm644 "art/fonts/Figtree[wght].ttf" "$S/usr/share/fonts/selenite/Figtree[wght].ttf"; install -Dm644 art/fonts/OFL-Figtree.txt $S/usr/share/licenses/selenite-desktop/OFL-Figtree.txt
# boot menu art
T=$S/usr/share/grub/themes/selenite; python3 - "$S" "$T" <<'P'
import sys; from PIL import Image, ImageEnhance, ImageDraw
S,T=sys.argv[1:]; b=Image.open(S+'/usr/share/wallpapers/SeleniteNight/contents/images/3840x2160.jpg').resize((1920,1080),Image.LANCZOS)
g=Image.new('L',(1920,1)); [g.putpixel((x,0),int(205-150*min(1,max(0,(x-500)/900)))) for x in range(1920)]
b=Image.composite(Image.new('RGB',b.size,(9,15,19)),b,g.resize(b.size)); b.save(T+'/background.png')
Image.open(S+'/usr/share/selenite/logo.png').resize((112,112),Image.LANCZOS).save(T+'/logo.png')
r=10; n=Image.new('RGBA',(r*8*2+32,)*2,0); d=ImageDraw.Draw(n); d.rounded_rectangle((0,0,n.width-1,n.height-1),r*8,fill=(159,232,197,255)); n=n.resize((r*2+4,r*2+4),Image.LANCZOS); w=n.width
for k,(x,y) in dict(nw=(0,0),n=(r,0),ne=(w-r,0),w=(0,r),c=(r,r),e=(w-r,r),sw=(0,w-r),s=(r,w-r),se=(w-r,w-r)).items():
    cw=4 if k in('n','c','s') else r; ch=4 if k in('w','c','e') else r; n.crop((x,y,x+cw,y+ch)).save(f'{T}/sel_{k}.png')
P
chr pacman -S --noconfirm --needed grub >/dev/null 2>&1 || true
for z in 16 22; do chr grub-mkfont -n "Figtree Regular" -s $z -o /home/builder/f$z.pf2 "/home/builder/selenite-desktop/stage/usr/share/fonts/selenite/Figtree[wght].ttf"; mv $A/home/builder/f$z.pf2 $T/figtree-$z.pf2; done
# one moon, used everywhere
P=$S/usr/share/plasma/plasmoids/org.selenite.start/contents; cp $P/ui/MoonGlyph.qml $P/code/moon.js $S/usr/share/selenite/hub/; cp $P/code/moon.js $S/usr/share/plasma/wallpapers/org.selenite.sky/contents/ui/; cp $P/code/moon.js $S/usr/share/sddm/themes/selenite/
for v in night day; do L=$S/usr/share/plasma/look-and-feel/org.selenite.$v/contents/previews; mkdir -p $L; cp art/previews/$v.png $L/preview.png; cp art/previews/$v-full.jpg $L/fullscreenpreview.jpg; done
# permissions do not survive the Windows filesystem, so set them all here
find $S -type d -exec chmod 755 {} +; find $S -type f -exec chmod 644 {} +; chmod 755 $S/usr/bin/* $S/usr/share/selenite/brand.sh
chmod 755 "$S"/usr/share/kglobalaccel/*.desktop   # the shortcut service only starts executable ones
chmod 755 $S/usr/lib/selenite/* $S/etc/grub.d/11_selenite
find $S -type f \( -name '*.sh' -o -name '*.qml' -o -name '*.js' -o -name '*.desktop' -o -name '*rc' -o -name '*.conf' -o -path '*/usr/bin/*' -o -path '*/usr/lib/selenite/*' -o -path '*/grub.d/*' \) -exec sed -i 's/\r$//' {} +
cp pkg/selenite-desktop/PKGBUILD $B/; sed -i "s/\${RELN:-1}/$(date +%s)/" $B/PKGBUILD
chr chown -R builder:builder /home/builder/selenite-desktop /repo; rm -f $A/repo/selenite-desktop-*
chr su builder -c 'cd ~/selenite-desktop && PKGDEST=/repo PKGEXT=.pkg.tar.zst makepkg -f -d --noconfirm' 2>&1 | grep -E 'ERROR|Finished|error' || true
rm -f $A/repo/selenite.db* $A/repo/selenite.files*; chr repo-add -q /repo/selenite.db.tar.gz $(cd $A/repo && ls *.pkg.tar.zst | sed 's#^#/repo/#'); ls -la $A/repo | awk 'NR>3{print $5,$9}'
