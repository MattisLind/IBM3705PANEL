set -eu
cd /tmp/herc
# TK4- has Hyperion's DEVHND layout but still uses 16-bit CCW counts.
sed -i '/dev->halt_device = commadpt_halt;/d; /DEVHND com3705_device_hndinfo = {/,/^};/s/^#ifdef VERS_MAJ/#if 1/' comm3705.c
sed -i "s/^herclin_LDADD = /herclin_LDADD = libhercu.la libhercd.la libherct.la /;s/^hercules_LDADD = /hercules_LDADD = libhercu.la libhercd.la libherct.la /" Makefile
make -j6 >/work/make.log 2>&1
make install >/work/install.log 2>&1
