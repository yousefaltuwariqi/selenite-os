s/Arch Linux install medium (%ARCH%, BIOS) with ^speech/Try or install Selenite with screen reader/
s/Arch Linux install medium (%ARCH%, BIOS)/Try or install Selenite/
s/^MENU TITLE Arch Linux/MENU TITLE Selenite OS/
s/Boot the Arch Linux install medium/Start Selenite/
s/It allows you to install Arch Linux or perform system maintenance.*/Nothing on this PC changes until you choose to install./
s/^\(APPEND archisobasedir.*\)$/\1 copytoram=n cow_spacesize=50% i915.enable_psr=0 i915.enable_panel_replay=0 xe.enable_psr=0 xe.enable_panel_replay=0 thunderbolt.host_reset=0 thunderbolt.clx=0 quiet splash loglevel=3 systemd.show_status=false/
s/^TIMEOUT 150/TIMEOUT 60/
