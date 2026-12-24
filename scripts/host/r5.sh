set -eu
cp -R /r5 /tmp/r5
cd /tmp/r5
# The isolated container has only lo. Select it for the scanner and peers.
sed -i 's/&& strcmp(ifa->ifa_name, "lo")/\&\& !strcmp(ifa->ifa_name, "lo")/' I3705/i3705_lib.c I327x/i327{1,4}_cc.c
python3 /src/instrument.py
for target in i3705 i3274 i3271; do
    make "$target" > /work/$target.log 2>&1
    cp BIN/$target /work/
done
