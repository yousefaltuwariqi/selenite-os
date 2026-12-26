#!/bin/sh
rm -f /etc/os-release
cp /usr/share/selenite/os-release /etc/os-release
printf 'Selenite \\r (\\l)\n\n' > /etc/issue
[ -e /etc/lsb-release ] && printf 'DISTRIB_ID="Selenite"\nDISTRIB_RELEASE="1.2"\nDISTRIB_DESCRIPTION="Selenite OS 1.2"\n' > /etc/lsb-release
# Steam's own window must not be pushed onto another graphics card, or it may never open. "selenite steam" sends its games to the best card instead.
f=/usr/share/applications/steam.desktop
if [ -f $f ] && ! grep -q '^Exec=/usr/bin/selenite steam' $f; then
    sed -i -e '/^PrefersNonDefaultGPU=/d' -e '/^X-KDE-RunOnDiscreteGpu=/d' -e 's#^Exec=/usr/bin/steam#Exec=/usr/bin/selenite steam#' -e 's/^Actions=/Actions=Safe;/' $f
    printf '\n[Desktop Action Safe]\nName=Open without graphics acceleration\nExec=/usr/bin/selenite steam --safe\n' >> $f
fi
[ -f /usr/share/applications/net.lutris.Lutris.desktop ] && sed -i 's#^Exec=lutris#Exec=/usr/bin/selenite gpu store lutris#' /usr/share/applications/net.lutris.Lutris.desktop
exit 0
