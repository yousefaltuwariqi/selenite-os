#!/usr/bin/env bash
# Does the installer keep or remove NVIDIA's driver on made-up PCs?   bash test/nvidia-rule.sh
cd "$(dirname "$0")/.."; R=$(sed -n '/^new=0; old=0/,/^\[ \$old = 1 \]/p' iso/airootfs/usr/local/share/selenite-live/prepare.sh); bad=0
[ "$(wc -l <<<"$R")" = 3 ] || { echo "FAIL the rule moved"; exit 1; }
t() { local got; got=$(lspci() { printf "$CARDS"; }; pacman() { echo removed; }; CARDS=$3; eval "$R"); [ "${got:-kept}" = "$2" ] && echo "PASS $1: $2" || { echo "FAIL $1: ${got:-kept}, wanted $2"; bad=1; }; }
t "no NVIDIA card (eGPU not plugged in)" kept ""
t "RTX 4070 laptop" kept "01:00.0 0300: 10de:2820 (rev a1)\n01:00.1 0403: 10de:22bd (rev a1)\n"
t "GTX 1660" kept "01:00.0 0300: 10de:2184 (rev a1)\n"
t "GTX 1060 only" removed "01:00.0 0300: 10de:1c03 (rev a1)\n01:00.1 0403: 10de:10f1 (rev a1)\n"
t "GTX 1050 laptop + RTX 4090 eGPU" kept "01:00.0 0302: 10de:1c8d (rev a1)\n05:00.0 0300: 10de:2684 (rev a1)\n"
t "only an NVIDIA sound chip listed" kept "01:00.1 0403: 10de:10f1 (rev a1)\n"
exit $bad
