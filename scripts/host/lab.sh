set -eu
cd /work/ncp
if [ -e commands ] || [ -e console.log ]; then
    echo "Archive this run and move commands and console.log aside before restarting" >&2
    exit 1
fi
export PATH=/work/install/bin:$PATH LD_LIBRARY_PATH=/work/install/lib
bash /src/inventory.sh
printf 'set cpu 128k\nb cpu\n' >r5.cnf
tcpdump -i lo -s0 -U -w channel.pcap 'tcp port 37051' 2>capture.log &
dump=$!
stdbuf -oL -eL /work/i3705 r5.cnf >r5.log 2>&1 &
sim=$!
trap 'kill -INT $dump 2>/dev/null || true; kill -KILL $sim 2>/dev/null || true; wait $dump || true' EXIT
mkfifo /tmp/cmd
export HERCULES_RC=/tmp/cmd
printf 'pause 3\nipl 148\npause 6\n/\npause 7\n/d t\n' >commands
tail -n +1 -F commands >/tmp/cmd &
timeout -k 2 2400 hercules -f mvs.cnf >console.log 2>&1
