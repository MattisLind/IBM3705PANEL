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

## Type 2 BSC, 2026-12-27

ISE 14.7, xc6slx16-2-ftg256, Speed level 1, controller, 40 ns clock.
Compare build/controller-real-s808n5ky with build/controller-real-nf1gqgs4.
The original seven files matched the former before edits. The latter
matches the working RTL and ROS, with all nine staged hashes checked.
The log is build/remediate-k2WMBZSh/ise-run. Reproduce with
`ISE_NETWORK_NONE=1 make resources`.

|XST metric|Baseline|Session 1|Nominal unused|
|---|---:|---:|---:|
|Slice LUTs|4358|4525|4587|
|Slice registers (FD variants)|1261|1278|16946|
|RAM64M|22|44|shared LUT capacity|
|RAM64X1D|2|6|shared LUT capacity|
|RAMB8BWER|2|1|63 half blocks|
|Bonded IOBs|131|137|49|
|Minimum period, ns|11.207|11.609| |
|Input setup, ns|11.792|14.006| |
|Output delay, ns|12.213|12.377| |

These are pre-map estimates. Neither occupied slices nor routing
margin can be derived from unused LUTs. The longest estimated register
path moved from a CPU register to adapter left, to a CPU register
feeding carry. LOAD to ICW RAM now limits input setup. Board timing
and synchronization are separate requirements. Five clock-mode bits
and New Sync account for the extra pins.

The 167 LUT increase includes an inference change. XST previously
absorbed snapshot into a block RAM read port. With a 35-bit word,
the four ICW reads (current, scan, entry, program selection) infer
distributed RAM copies. Only the ROS still uses block RAM. Revisit
sharing the two snapshot addresses before widening ICWs in Session 2.
XST reported 41 warnings versus 32 previously. Scanner truncations at
61, 136 and 139 are zero extension of ternary constants followed by
narrowing to values that fit. OUT 44 ignores bit 11 and snapshots
only expose SDF [9:2], explaining unused saved_out and low snapshot
bits. Two snapshot RAM replicas also have unused outputs. No inferred
latch or clock generation was needed. Existing CA truncation and
unused debug signals remain separate work.

NGDBUILD completed with zero errors and warnings. MAP stopped at
Security 9c and Map 258 (FLEXnet -5,357 and -9,57, no usable license
in the network-isolated container). PAR and TRCE did not run. Actual
fit, slack and post-route period remain blocked.

## BSC response variants, 2026-12-27

The [recovery and timing tests](verification.md#bsc-response-variants-2026-12-27)
change the simulation peer, scanner bench and host checks only.
The synthesis inputs are unchanged. No ISE run was made. The Type 2
XST estimates above and the MAP license limitation still apply.
Replay clocks measure simulated events, not routed timing.

### Informer 213 and Docker networking

On the bench Mac, running ISE 14.7 with Docker host networking passed
XST and NGDBUILD but failed at MAP with `Map:258` and FLEXnet `-9,57`
(wrong host ID). Docker did not expose the configured license MAC even
when passed alongside `--network host`. To reproduce the host-network
test, use `ISE_NETWORK_HOST=1 ISE_TOP=smi_ipl python3 scripts/ise.py`.
Host mode takes precedence over ISE_NETWORK_NONE.

For the node-locked installation, use `ISE_TOP=smi_ipl python3 scripts/ise.py`
from the repository root with build/ros.hex present and both network
override variables unset. This uses the default bridge and the configured
ISE_LICENSE_MAC. The older isolated results above are historical.

On 2027-01-02, resuming the same translated XC6SLX9 design at MAP
with the licensed bridge configuration succeeded through BITGEN.
MAP reported 4,146 of 5,720 LUTs. PAR reported no unrouted connections
and zero timing errors under the 20 ns oscillator and 80 ns core
constraints. These constraints do not verify external SMI or SRAM
setup and hold times.
