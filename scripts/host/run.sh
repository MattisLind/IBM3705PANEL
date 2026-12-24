set -eu
export PATH=/work/install/bin:$PATH LD_LIBRARY_PATH=/work/install/lib
mode=${1:-smoke}
if [ "$mode" = mvs ]; then bash /src/inspect.sh >inspect.log 2>&1; fi
mkdir -p "$mode"
cd "$mode"
# Do not let a previous capture satisfy this run.
: >trace.log
: >after-05.bin
: >trace_A.log
printf 'set cpu 256k\nb cpu\n' >r5.cnf
tcpdump -i lo -s0 -U -w channel.pcap 'tcp port 37051' 2>capture.log &
dump=$!
stdbuf -oL -eL /work/i3705 r5.cnf >r5.log 2>&1 &
sim=$!
trap 'kill -INT $dump 2>/dev/null || true; kill -KILL $sim 2>/dev/null || true; wait $dump || true' EXIT
sleep 1
export HERCULES_RC=/src/$mode.rc
cfg=/src/smoke.cnf
if [ "$mode" = mvs ]; then cfg=mvs.cnf; fi
timeout -k 2 95 hercules -f "$cfg" >console.log 2>&1
