#!/usr/bin/env bash
# Are external NVIDIA cards, and only those, kept awake and at full speed?   bash test/egpu-steady.sh   (uses a made-up /sys)
cd "$(dirname "$0")/.."; P=$PWD/desktop/usr/lib/selenite; bad=0; T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
mk() { mkdir -p "$T/$1/sys/devices/pci0000:00/$2/power" "$T/$1/sys/devices/pci0000:00/$2/link" "$T/$1/sys/bus/pci/devices"; local d="$T/$1/sys/devices/pci0000:00/$2"; echo "$3" > "$d/vendor"; echo "$4" > "$d/class"; echo "$5" > "$d/removable"; echo auto > "$d/power/control"; echo 1 > "$d/link/l1_aspm"; ln -sfn "$(realpath --relative-to="$T/$1/sys/bus/pci/devices" "$d")" "$T/$1/sys/bus/pci/devices/${2##*/}"; }
ck() { [ "$2" = "$3" ] && echo "PASS $1" || { echo "FAIL $1: got '$2', wanted '$3'"; bad=1; }; }
prep() { ROOT="$T/$1" sh $P/egpu-prepare "/devices/pci0000:00/$2" && echo external || echo no; }
A=0000:00:07.0; B=$A/0000:03:00.0; C=$B/0000:04:00.0; G=$C/0000:05:00.0
# a dock whose port the kernel marks as removable
mk dock $A 0x8086 0x060400 fixed; mk dock $B 0x1b21 0x060400 removable; mk dock $C 0x1b21 0x060400 removable; mk dock $G 0x10de 0x030000 removable
ck "eGPU is recognised" "$(prep dock $G)" external
for x in $A $B $C $G; do ck "  ${x##*/} stays awake" "$(cat "$T/dock/sys/devices/pci0000:00/$x/power/control") $(cat "$T/dock/sys/devices/pci0000:00/$x/link/l1_aspm")" "on 0"; done
ck "driver told not to save power" "$(grep -c 'DynamicPowerManagement=0x00' "$T/dock/run/modprobe.d/zz-selenite-egpu.conf")" 1
# the same dock on firmware that forgets the mark
mk quiet $A 0x8086 0x060400 fixed; mk quiet $B 0x1b21 0x060400 unknown; mk quiet $G 0x10de 0x030000 unknown; mkdir -p "$T/quiet/sys/bus/thunderbolt/devices/0-1"; echo 1 > "$T/quiet/sys/bus/thunderbolt/devices/0-1/authorized"
ck "eGPU without the kernel's mark" "$(prep quiet $G)" external
# a gaming laptop's own card, also with some Thunderbolt device plugged in
mk own 0000:00:01.0 0x8086 0x060400 fixed; mk own 0000:00:01.0/0000:01:00.0 0x10de 0x030000 fixed; mkdir -p "$T/own/sys/bus/thunderbolt/devices/0-1"; echo 1 > "$T/own/sys/bus/thunderbolt/devices/0-1/authorized"
ck "a laptop's own card is left alone" "$(prep own 0000:00:01.0/0000:01:00.0)" no
ck "  and may still save power" "$(cat "$T/own/sys/devices/pci0000:00/0000:00:01.0/0000:01:00.0/power/control")$(ls "$T/own/run" 2>/dev/null)" auto
# the speed hold
cat > "$T/smi" <<'M'
#!/bin/sh
case "$*" in *clocks.max.graphics*) echo 3105 ;; *clocks.max.memory*) echo 14001 ;; -L) ;; *) echo "$*" >> "$LOG" ;; esac
M
chmod +x "$T/smi"; sed "s#/usr/lib/selenite/egpu-prepare#$P/egpu-prepare#" $P/egpu-steady > "$T/steady"
export LOG="$T/log"; : > $LOG; ROOT="$T/dock" SMI="$T/smi" sh "$T/steady"; ck "eGPU held at full speed" "$(tr '\n' ';' < $LOG)" "-i 0000:05:00.0 -pm 1;-i 0000:05:00.0 -lgc 2070,3105;-i 0000:05:00.0 -lmc 14001,14001;"
: > $LOG; ROOT="$T/own" SMI="$T/smi" sh "$T/steady"; ck "a laptop's own card is not" "$(cat $LOG)" ""
exit $bad
