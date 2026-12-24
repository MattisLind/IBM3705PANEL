set -eu
part=xc6slx16-2-ftg256
mkdir -p build
cp ros.hex build/
for src in *.v; do echo "verilog work \"$src\""; done >ccu.prj
echo 'NET "clk" TNM_NET = clk;
TIMESPEC TS_clk = PERIOD "clk" 40 ns HIGH 50%;' >ccu.ucf
printf 'run\n-ifn ccu.prj\n-ifmt mixed\n-ofn ccu.ngc\n-ofmt NGC\n-p %s\n-top %s\n-opt_mode Speed\n-opt_level 1\n' "$part" "$TOP" >ccu.xst
xst -ifn ccu.xst -ofn ccu.syr
# Other memories can also use block RAM. Check the ROS inference directly.
grep -Ei 'RAM <Mram_rom>.*implemented as a BLOCK RAM.*<ros_word>' ccu.syr || {
    echo 'XST did not confirm block RAM for the bootstrap ROS' >&2
    exit 1
}
ngdbuild -p "$part" -uc ccu.ucf ccu.ngc ccu.ngd
map -w -p "$part" -o ccu_map.ncd ccu.ngd ccu.pcf
par -w ccu_map.ncd ccu.ncd ccu.pcf
trce -v 10 -u 10 ccu.ncd ccu.pcf -o ccu.twr
grep 'All constraints were met' ccu.twr
grep -E 'Number of RAMB(8|16)BWERs:[[:space:]]+[1-9]' ccu_map.mrp || {
    echo 'No mapped block RAM' >&2
    exit 1
}

grep -Ei 'occupied Slices:|Slice LUTs:|Slice Registers:|RAMB.*BWERs:|DSP48|bonded IOBs:|BUFG.*:' ccu_map.mrp | head -15
grep -Ei 'slack:|minimum period|timing errors' ccu.twr | head -8
