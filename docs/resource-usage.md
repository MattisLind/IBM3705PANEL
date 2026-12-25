# XC6SLX16 implementation measurements

Run `make fpga` with Docker and the installed Linux amd64 ISE 14.7 image. The launcher reads the sibling HP21xx_IO_FPGA/config/toolchain.local.json without modifying it. On a standalone machine set ISE_CONFIG to an equivalent JSON file or set ISE_IMAGE, ISE_LICENSE_MAC and ISE_CONTAINER_LICENSE_FILE in the environment. The default image is hp21xx-ise:14.7. It must contain /opt/Xilinx/14.7/ISE_DS and have access to a valid license. No image is pulled. Each run prints its own fresh directory containing ccu.syr, ccu_map.mrp, ccu.par and ccu.twr. The filenames retain the old stem regardless of synthesis top.

## Integrated controller with low DSR monitor service, 2026-12-24

Run `make resources` or `make fpga` for one integrated route with the
256 × 16 bootstrap ROS in block RAM. Use `make resources-ccu` only for
a standalone CPU measurement. XST must confirm that Mram_rom absorbs
ros_word into block RAM. MAP counts below cover the entire controller.

The latest route is `build/controller-real-0sb28y35` on xc6slx16-2-ftg256.
TRCE reports **16.092 ns minimum period**, 23.908 ns slack at 40 ns
and zero timing errors. The constraint covers the internal clock.
Board pin assignments, external timing and physical SRAM are outside
this measurement.

| MAP resource | Used | Available |
|---|---:|---:|
| Occupied slices | 1,273 | 2,278 |
| Slice LUTs | 3,885 | 9,112 |
| Slice registers | 1,127 | 18,224 |
| Bonded IOBs | 117 | 186 |
| RAMB8BWER | 2 | 64 |
| RAMB16BWER | 0 | 32 |
| DSP48A1 | 0 | 32 |

The launcher stages the selected Verilog, scripts/ise.sh and ros.hex
in a fresh directory mounted at /work. Compare sources.sha256 and
the effective build/ros.hex with the project inputs for each measurement.
See build/read12/audit for the checks at the time of this route.

## Earlier integrated block RAM routes

Each directory is under build/ and contains the corresponding MAP and
TRCE reports. All met the 40 ns internal constraint.

| Milestone | Directory | Slices | LUTs | Registers | RAMB8BWER | Period (ns) |
|---|---|---:|---:|---:|---:|---:|
| Line 23 and short override | controller-real-zb_1my2o | 1271 | 3886 | 1127 | 2 | 18.014 |
| Line 20 | controller-real-wuyjq9s8 | 1265 | 3965 | 1133 | 2 | 16.953 |
| CSB1 service | controller-real-je86r8dd | 1264 | 3959 | 1132 | 2 | 17.019 |
| Attention | controller-real-021t9xvg | 1147 | 3633 | 1125 | 1 | 14.241 |
| Scanner ABAR | controller-real-majp6oqe | 1176 | 3698 | 1112 | 1 | 14.353 |
| Five levels | controller-real-w3w51ylp | 1138 | 3531 | 1104 | 1 | 16.548 |
| Type 2 validity | controller-real-kowmgbbz | 705 | 2036 | 540 | 1 | 14.544 |
| Initial wrapper | controller-real-1rp1o6sw | 662 | 2018 | 516 | 1 | 14.039 |

## Standalone CCU with block RAM ROS

The preserved build/ise reports predate the wrapper and exclude CA2
and arbitration. They lack a source hash. MAP shows 625 slices, 1866
LUTs, 401 registers, 173 IOBs and one RAMB8BWER. TRCE gives 13.572 ns
minimum period, 26.428 ns slack and zero timing errors.

## Type 2 SDLC snapshot, 2026-12-25

The single integrated measurement used network isolation, now selectable
with `ISE_NETWORK_NONE=1 make resources`. Preserve
`build/controller-real-wx7wszx6` and `build/pu20/{route,audit}`.
All six staged inputs and the effective build/ros.hex matched. XST
confirmed Mram_rom absorbing ros_word in block RAM. Its estimates were
4,324 slice LUTs, 1,220 slice registers, 124 bonded IOBs, two RAMB8BWERs,
one BUFG and 11.092 ns minimum period. NGDBUILD finished. MAP failed
with Security 9c, FLEXnet -9,57, wrong host ID and Map 258 in this
network-none environment. There is no mapped slice count, routed period,
slack or timing-error count for this implementation. The last successful
route above predates the serial hardware. Use a license valid in the
isolated environment for future measurements.

The TSO prompt tests change only the simulation harness, host tools,
targets and documentation. No integrated FPGA source changed for TSO.
The SDLC estimates and isolated MAP license limitation above still apply.

## Integrated 020 and 023 scanner, 2026-12-25

The initial `ISE_NETWORK_NONE=1 make resources` scanner run, before
the CA2 changes for LOGON, is in `build/controller-real-hghv35o6`. See the console log
`build/bsc23-AxblDHBS/route`. The staged controller, IPL, CA2, CCU
and ros.hex compared byte for byte with the working sources. XST
absorbed ros_word into Mram_rom (256 × 16). It estimated 4,447 slice
LUTs, 1,269 slice registers and one block RAM/FIFO. NGDBUILD finished.
MAP stopped with Map:258 and FLEXnet -9,57 (invalid host). Occupied
slices, mapped utilization, period, slack and timing error count are
unavailable. The earlier routes measure different RTL.

```sh
r=build/controller-real-hghv35o6
for f in rtl/{controller,ipl,ca2,ccu}.v build/ros.hex; do
    cmp "$f" "$r/$(basename "$f")" || exit 1
done
```

The subsequent 01 and 09 chaining changes required a fresh measurement.
The final RTL ran once under the same command in
`build/controller-real-6_gnu2uw` (log `build/bsc23-AxblDHBS/route-ca`).
XST estimated **4,453 slice LUTs, 1,269 slice registers, 131 bonded
IOBs and one block RAM/FIFO**, with ros_word absorbed by Mram_rom.
NGDBUILD completed. MAP stopped at Map:258 with FLEXnet -9,57.
Occupied slices, routed utilization, period, slack and timing error
count remain unavailable. All six staged hashes and the original
source comparisons passed.

```bash
r=build/controller-real-6_gnu2uw
(cd "$r" && sed 's/ /  /' sources.sha256 | shasum -a256 -c -)
for f in rtl/{controller,ipl,ca2,ccu}.v build/ros.hex; do
    cmp "$f" "$r/$(basename "$f")" || exit 1
done
```
## Scanner and serial module extraction

The network-isolated ISE run staged the controller, IPL, CA2, CCU,
scanner, SDLC line, and BSC line in `build/controller-real-s808n5ky`.
All staged source hashes and RTL comparisons passed. XST estimated
**4,358 slice LUTs, 1,261 slice registers, 131 bonded IOBs, and one
block RAM/FIFO**, with the bootstrap ROS inferred as block RAM.
NGDBUILD completed. MAP stopped at Map:258 with FLEXnet -9,57, which
leaves mapped utilization and timing unverified. The console log is in
`build/scanner-split-zBHUUYq7/ise.log`.
