set -eu
bash /src/r5.sh
cp -R /work/Hercules_for_TK4-_Update_08 /tmp/herc
cd /tmp/herc
cp '/r5/Hercules files/comm3705.c' .
cp /work/Architecture_dependencies/ARM_cmpsctst.h cmpsctst.h
for name in dyn75.c tcpip.c; do cp /work/Architecture_dependencies/64-bit_$name $name; done
autoreconf -fi >/work/auto.log 2>&1
CFLAGS="-O1 -fcommon -Wno-error" ./configure --prefix=/work/install --disable-optimization --disable-nls >/work/configure.log 2>&1
bash /src/finish.sh
