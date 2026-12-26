# shared helpers for running things inside the Arch build root.
# Mounts are set up once and shared, so several jobs can run at the same time.
A=/opt/selenite/arch
enter_setup() {
  exec 9>/run/selenite.lock; flock 9
  mountpoint -q $A         || mount --bind $A $A
  mountpoint -q $A/proc    || mount -t proc proc $A/proc
  mountpoint -q $A/sys     || mount -t sysfs sys $A/sys -o ro
  mountpoint -q $A/dev     || mount --rbind /dev $A/dev
  mount --make-rslave $A/dev
  mountpoint -q $A/run     || mount -t tmpfs run $A/run -o mode=0755
  mountpoint -q $A/tmp     || mount -t tmpfs tmp $A/tmp -o mode=1777
  [ -L $A/etc/resolv.conf ] && rm -f $A/etc/resolv.conf
  cat /etc/resolv.conf > $A/etc/resolv.conf
  flock -u 9; exec 9>&-
}
chr() { enter_setup; env -i HOME=/root TERM=xterm LANG=C.UTF-8 PATH=/usr/bin:/usr/bin/core_perl:/usr/local/bin chroot $A "$@"; }
