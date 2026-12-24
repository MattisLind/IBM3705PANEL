# Reproduce the local IPL test

Run from the repository root with Git, Python 3, a C/C++ toolchain, Make and Verilator 5 (tested with Apple Clang and Verilator 5.054 on macOS). The first run needs GitHub access. All generated files live under ignored build/. The manuals and KiCad design are independent of the build.

* `make reference` clones [R5 at 73994e8](https://github.com/snhstq/IBM3705_R5/tree/73994e8d6b1dd3b20903a7cb4da9fbeb70b84ea4) into build/r5, checks the revision and tracked files, builds a headless version of its CPU and writes build/ros.bin, ros.hex, steps and event. A pre-existing checkout there must be clean and at that revision.
* `make check` regenerates the reference and compares each retirement. The test stops on the first mismatch or after 50,000 clocks per run. `make wave` repeats it with build/ipl.vcd, including the failing cycle if a comparison fails.
* `make fpga` and `make resources` run the same single ISE route with the bootstrap ROS in block RAM. See [measurements](resource-usage.md).

The headless executable uses R5's cpu_reset, cpu_boot and sim_instr directly, without SIMH command processing, panels, sockets, scanner or timer threads. scripts/reference.py moves the nested CRC function to file scope for Clang, traps out-of-range storage accesses, inserts hooks around external transfers, PutMem and retirement, and uses the i3705_sys.c opcode table for mnemonics. Scanner service, command prompts, debug callbacks and scheduler events abort if invoked. The harness limits execution to 1,000 instructions and ten seconds. It cross-checks the boot copy against the source array and checks SHA-256 hashes for the image and baseline trace. The image is extracted locally and excluded from version control.

The 512-byte R5 maxiROS SHA-256 is `77020b056235d680978a318771d873ef529362c42cb78efa3de84134f89422d0`. Volume 1 PDF pp. 185–190 describes the IPL sequence, sequential transfer from zero, level 1 and forced entry at X'00010'. The precise image and length come from R5, without independent comparison to an IBM physical ROS dump.

## Trace and result

Each whitespace-delimited line uses hexadecimal fields in this order.

    PC opcode mnemonic level group C Z R0 R1 R2 R3 R4 R5 R6 R7 IO value write_count writes...

IO is zero, 100 + input port or 200 + output port. Group-register aliases are internal. Each write is (byte address << 8) | byte value. Compare the multiset within one instruction because R5 writes ST bytes individually in descending order and the bus combines lanes. No expected trace field drives the CPU. Reads use the testbench RAM and the device model below.

| Start | Retirements | Clocks | Memory transactions after LOAD |
|---|---:|---:|---:|
| Preloaded | 479 | 1078 | 577 |
| RTL LOAD | 479 | 1590 | 577 |
| Repeat LOAD, random delays | 479 | 5934 | 577 |
| Repeat LOAD, random delays and channel request | 485 | 5969 | 583 |

The testbench also checks the machine cycle sequence for every mnemonic against the IBM charts independently of R5. The 479-instruction path takes 479 I1, 78 I2 and 10 I3 cycles, plus 512 CS1 cycles with RTL LOAD. The event run adds six I1 cycles. Counts stay fixed as memory latency changes. The clocks column counts FPGA clocks.

Each RTL LOAD starts with all 512 RAM bytes inverted relative to ROS and checks each copied byte, address and lane. Remaining RAM persists across runs. Random delays use MT19937 seeded with 3705 and add 0–8 cycles per transaction. A separate invalid-opcode test expects a fault at X'10' for 0000. The baseline uses 479 instruction reads, six LH reads, 62 STH writes and ten three-transaction STs.

## Why this is the channel wait

Volume 1 p. 190, type 2/3 sequence, distinguishes the program-requested interrupt from the later host command. Volume 2 p. 16 describes Sense, Write IPL and subsequent control word fetches. In the baseline, 0082 at X'10' starts the group save. OUT 57 = 0088 at X'100' selects the first CA and requests level 3. Suppressing that local response produces a loop back from X'110' to X'FC'. With the response, BB at X'10A' branches to X'112'. OUT 57 = 193E at X'164' clears the request.

The first host-dependent poll begins at retirement 466. At level 1, group 0, the code writes 0008 to 72, reads 76 and 77, tests both and branches from X'174' to X'168'. Two passes end at retirement 479 with C=1, Z=0, R0=00168, R3=00008, R5=0FF37, other registers zero. This is active polling. A second test asserts the CA1 request after the second pass. IN 77 returns 0008 and BB at X'172' takes the branch to X'176' at retirement 485. This proves response to the request bit only. No CCW, status exchange or host payload has been simulated.

## Device assumptions

* CA1 interface A enabled, CA2 absent. R5 startup values follow i3705_chan_T2.c lines 640–648. Instead of asynchronous scheduling, the reference applies exec_pci's request-side effects immediately after OUT 57 bit 0080. The R5 CPU performs the reset on bit 0010. Both tests keep other interrupt sources inactive.
* The C++ responder acknowledges immediately. It supplies 79=0009 (FET and escape jumper absent), 7D=0, 76=0, 7E=2 (IPL), 58=8 and 55=0811 (selected, reset, program request) for the observed reads. R5 recomputes 76 on IN, dropping the adapter startup 0400. Register 77 reflects the modeled request latch. OUT 57 changes this latch. Other outputs are checked but have no device side effects. These fixed inputs are valid only on the tested path. Unknown inputs fail.
* The baseline external event is absent. The positive test injects the request at a retirement boundary independent of memory delay. Neither test runs a real interrupt handler or establishes general adapter behavior.

## Type 2 Write IPL (2026-12-23)

Run from the root. All extraction products and disposable disks stay in
ignored build/. No installation jobs are needed.

* `make check` includes the original standalone regressions and
  `make check-ipl`, which uses the public 14-byte synthetic program.
* `make replay-smoke replay-ncp` reads each existing build/host/{smoke,ncp}
  capture. Required files are channel.pcap, r5.log, trace.log, trace_A.log
  and after-05.bin. The extractor identifies both sockets from r5.log,
  deduplicates TCP bytes by sequence number and rejects gaps. It skips
  undefined header bytes 1–3. Only 05 carries host data in this prefix.
* `make host-ncp-check` independently checks the preserved R5 installation.
* `make live-ncp` first runs offline N16A, then requires the installed
  build/host/install tree, Docker image ibm3705-host:24.04 and stopped
  ncp disks and mvs.cnf. It creates a new private build/host/rtl-*,
  copies the disks, and runs Hercules on isolated loopback port 37051.
  Only that disposable directory and read-only binaries and bridge are
  mounted. The bridge passes bus bytes over standard I/O to native
  Verilator. It accepts a separate idle tag socket. The live checker
  requires the recorded prefix and payload, ignoring undefined addresses.
  The container terminates the disposable guest after the exchange.
  Never reuse those disks for installation or recovery.

| Offline input | Clocks to completion (fast / delayed, zero-based) | R5 retirements compared | Result |
|---|---:|---:|---|
| Smoke | 1732 / 4798 | 51 | 0404, loop 040C, status 0C |
| N16A | 716269 / 1694538 | 82 | 0404 to 0412, status 0C |

Each run resets the CCU and copies synchronous ROS into writable storage.
The integrated test uses no retirement trigger. A valid command waits for
adapter readiness. Delayed runs vary data arrival, response readiness
and storage acknowledgement with seed 3705. Requests must stay stable.
A missing final byte must leave the loader waiting for 500 clocks before
a new LOAD. A separate 13-byte synthetic CCW with module length 14
returns 01. The simulation bound is three million clocks per run.

The bus prefix was 0660 then 03 03 04 03 04 05, with final flags 60,
chain 40 and count 0108. Responses were 0C 0C 02 0C 0C 02 0C 0C.
At 00176, IN 55 gives 0100 after the preamble versus 0101 in smoke.
R5 clears selection when it returns status. The checker compares PC,
opcode, level, next IAR, R1/R3/R5/R7 and IN77 from 00176, skipping
0194–019E because data arrival changes the poll count. The recorded
128-line N16A trace ends during storage clearing. Comparison stops after
its first full loop at 00464. Later checks use the adapter log and wire.

The adapter read 8FF8 0400 at 01FA. At level 1 retirement of 001EE
(1007) to 00404, all 264 bytes at 0400–0507 matched both wire and R5
RAM, beginning 01 00 01 08 BA 00 04 12. The next address was 0508,
residual 02F6. Level 1 BA00 linked R2=00408 and branched to 00412.
N16A then cleared storage, wrote 0400 to 54 and 003E to 57. Only then
did the adapter present 0C. Smoke instead wrote 0C00 and 0018.

### Live result

The initial live run stalled at Sense. R5 Hercules comm3705.c lines
966–977 read up to 256 bytes and then wait separately for status.
Docker coalesced 02 and 0C. The bridge now delays 100 ms after 02,
a transport workaround without a TCP message-boundary guarantee.
The retry in build/host/rtl-2njv9biw passed the same 82 retirement
checks and all 264 bytes. console.log records 05 count 0108, 264
bytes sent, lock release and the next 03. The original live test ended
after IPL completion. R5's capture continues with 03 then
09 count 0178 (Write Break). Full NCP activation remains R5-only.
No new integrated ISE utilization or timing claim is made.

## N16A Write Break

Run `make replay-break` with the same five ncp capture files listed
above. scripts/host/replay.py uses packets.py to extract into ignored
build/break.* and checks the following headers after 05. The final
header marks the boundary. Its data and status are outside this run.

| CCW | Flags | Chain | Count | Host data bytes | Reply |
|---|---|---|---|---:|---|
| 03 | 20 | 40 | 0001 | 0 | 0C |
| 09 | 60 | 00 | 0178 | 376 | 0C |
| 03 | 20 | 40 | 0001 | 0 | 0C |
| 01 | 60 | 00 | 0200 | deferred | deferred |

sim/replay.cpp keeps the same machine running from LOAD. Fast and
delayed runs reached the boundary at clock indices 717235 and 1701498.
Both retained the 82 synchronized comparisons and the 264-byte IPL
RAM check. The delayed test includes eight forced clocks of status
backpressure. Separate runs withheld the final byte for 500 clocks
and reset during a stalled write after 101 acknowledgements. A fresh
LOAD after these tests completed the exchange. Each run has the same
three-million-clock bound. The public check target needs no host files.

Before 09 the loader had written 040C to 50 and 200C to 55. The
adapter showed 0140/0900/0200 at 55/5A/5C. Both reads at 040C and
040E returned 8801 FE88. The bench checked every DMA lane, address
and byte, then compared 1FE88–1FFFF against TCP at the last write
acknowledgement. The next pointer was 20000, residual 0088, INCWAR
0410 and OUT 55 latch 000C. No write followed at 20000 or zero.

R5 trace_A.log shows 0140 at 55 before setting channel stop and
0141 after service. These are asynchronous snapshots. Revised RTL
shows 2141 after rearm and release until reply acceptance. RTL checks
the intervening IN 55 value 0160 with stop set, command register
0220, and the loader's ordered OUTs to 50/55/54/57 with values
0400/2000/0400/003E. Only after release does 0C become valid.
The R5 retirement trace ends in the earlier clear loop and after-05.bin
covers IPL only. No post-09 R5 RAM or instruction-by-instruction
comparison is available. Only software R5 has reached VTAM IST093I.

Run `make live-break` with the same stopped guest and prerequisites
as live-ncp. It runs replay first and uses scripts/host/live.py with
a fresh disk copy, the same bus/tag order and Sense pacing. Hercules
comm3705.c handles 09 like 01 and waits for one status byte. The
bridge checks the console for 376 bytes sent, lock release, then
03 and 01. The bench checks the corresponding live headers and data.

The final isolated live run passed at clock index 717235 with the
same 82 comparisons and both payload checks. See
`build/host/rtl-fanbwhwj/console.log` for Hercules lock release and
the subsequent 03 and 01. The guest sent 512 bytes for 01. The
bench stopped after reading its header and supplied no 01 status.

## First ordinary Write

Run `make replay-write` with the same private N16A files as replay-break.
The extractor checks both recorded CWs in trace_A.log and extends
the reassembled bus through 512 decimal data bytes for 01, a 03
(20/40/0001) and the next 01 header. Both Writes use 60/00/0200.
The expected additional responses are 0C 0C in wire order.
The original replay-break still stops at the first 01 header.

Fast and delayed boots reached the second header at clock indices
718475 and 1708420. Each retained the 82 early comparisons, IPL and
Break checks. Both reads at 0400 and 0402 returned 8800 0000.
Every enabled lane and byte at 00000–001FF matched TCP, including
a full RAM comparison on the final acknowledgement. At that point
the pointer reached 00200, residual 0000, INCWAR 0404 and control
0000. The request appeared with 55=0100 and 5C=4020. The
[loader service](instruction-set.md#first-ordinary-write) left
55=2101 after rearming (baseline 0101) and prepared 8800 0200 at 0400 before the next Write.

Delayed replay stalls memory and input and holds each data command
after IPL under status backpressure for at least eight clocks.
Separate boots withheld byte 512 for 500 clocks and asserted LOAD
during a stalled 01 write after 101 acknowledgements. Each boot
checks the 512 ROS copy transactions against build/ros.bin, including
the successful delayed reboot. The three-million-clock bound remains.
The post-01 comparisons use wire data and adapter state. The original
R5 retirement and RAM evidence still covers only the earlier IPL path.

### Live ordinary Write

`make live-write` runs replay first and uses the live-ncp prerequisites
and isolation procedure. The run in `build/host/rtl-omz2dsq9/console.log`
passed at clock index 718475. Device 0660 released 09, 03, 01
(512 bytes sent) and 03 in order, then issued 01 again. The console
checker matches consecutive device events. Removing the first 01
release in a temporary log caused the expected rejection. Hercules
sent the second payload, but the bench stopped after validating its
header and the prepared CW. No second Write status was returned.
VTAM IST093I remains a software R5 result only.

## Second ordinary Write

Run `make replay-write2` with the local N16A reference capture.
One boot continues through both ordinary Writes and their following
03 commands. Fast and delayed replay reached the third 01 header
at clock indices 719729 and 1714687. No divergence required an RTL
change. The bench checks CW fetches, every DMA lane and byte, the
full 512-byte block on final acknowledgement, interrupt timing,
service I/O and 0C responses in order. Delayed runs stall memory
and hold each Write status for eight clocks. Two separate boots
complete the first Write, then withhold the last byte of the second
for 500 clocks or assert LOAD during a stalled second DMA write
after 101 bytes. The subsequent delayed boot succeeds.

With the reference guest stopped, `make live-write2` used fresh
disk copies and isolated loopback. See
`build/host/rtl-ooqypfu5/console.log`. Device 0660 released
09, 03, 01, 03, 01, 03 consecutively and issued 01 at RTL clock
index 719729. Removing the second Write release from a temporary
copy under build/ failed the console check at device event 51.
Only the third header (60/00/0200 for flags/chain/count) was
consumed by the bench. Level 1 wrote all eight bytes of 90A1 FFD8
and 8760 0428 at 0400–0407. No third command entered RTL.

R5 trace_A.log corroborates both CWs and asynchronous adapter
snapshots. The synchronized comparison remains 82 retirements,
since trace.log ends in the initial clear loop. after-05.bin
covers only the 264 IPL bytes compared here. IST093I remains
verified only with software R5.

## Third ordinary Write

Run `make replay-write3` with the N16A evidence under build/host/ncp.
Fast and delayed replay reached the fourth header at clock indices
720969 and 1721608. One boot executes 05, 09, three ordinary Writes
and the intervening commands. At decimal bus offset 1770, 01 with
flags 60, chain 00 and count 0200 supplies 512 bytes. The bench
checks four CW halfword reads, each enabled DMA lane and byte, then
both RAM ranges 1FFD8–1FFFF and 00428–005FF on final acknowledgement.
There is one service and one 0C for the entire Write. At offset 2290
the following 03 has count 0001, no payload and status 0C.

Delayed replay forces stalls around the split, including both reads
of the successor CW, and holds status for eight clocks. Separate
runs complete both preceding Writes before withholding the last
third Write byte for 500 clocks or asserting LOAD with byte 39
(zero based) stalled. The same model then boots successfully with
delays. Each replay has a three-million-clock bound.

### Live third Write

With Docker idle, `make live-write3` repeated replay and used fresh
disk copies on isolated loopback. See
`build/host/rtl-wk3m2d9h/console.log`. Device 0660 released
09, 03, 01, 03, 01, 03, 01, 03 consecutively. Removing the third
Write release in build/missing-third.log failed at device event 60.
Live RTL reached the fourth header at clock index 720969. Hercules
sent its payload. The bench consumed only the header at offset 2298
(01, flags 60, chain 00, count 0200), verified the prepared CW
8800 0600 and stopped before asserting cmd_valid.

R5 trace_A.log supplies asynchronous snapshots and CW evidence.
The synchronized R5 comparison remains 82 retirements and 264 IPL
bytes from after-05.bin. Only software R5 has reached IST093I.

## Full N16A load

Run from the root with the pinned R5 tools and local captures described
above. Keep the installation guest stopped. The load test needs
channel.pcap, r5.log, trace.log, trace_A.log and after-05.bin under
build/host/ncp. The live test additionally needs Docker, the host image,
installed Hercules binaries, mvs.cnf and the existing disposable-source
DASD set. No installation job is part of these commands.

    make check replay-smoke replay-ncp host-ncp-check replay-break replay-write replay-write2 replay-write3
    verilator --lint-only rtl/ipl.v rtl/ccu.v rtl/ca2.v
    make replay-load
    docker ps
    make live-load

The previous targets passed before and after the change. The final
combined test output is in build/loadproof/final-check. The synthetic
CCU vectors in sim/check.cpp and isolated adapter test in sim/ca2.cpp
run under make check without MVS data. They exercise stalled operations,
branch count, parity, arithmetic and offset flags, EXIT, extended DMA,
validity reset, channel stop and held attention.

### Deterministic replay

scripts/host/replay.py reassembles the two directions with streams_for.
Only unused header bytes 1–3 are skipped. The prefix contains 326
completed commands and 328 reply bytes including both Sense data bytes.
Each post-IPL transfer follows a 03. All 161 data records match the
independent hex dumps in trace_A.log. The 162 CW entries in
build/load.cw contain payload offset, INCWAR and two halfwords in hex.
The third full block consumes two entries. Offsets and sizes below
are decimal, while opcodes, CWs and storage addresses are hexadecimal.

| Header offset | Command | Bytes | CW or result |
|---:|---|---:|---|
| 42 | 05 | 264 | 8FF8 0400 |
| 322 | 09 | 376 | 8801 FE88, stop at 20000 |
| 714 | first 01 | 512 | 8800 0000 |
| 1770 | third 01 | 512 | 90A1 FFD8 then 8760 0428 |
| 2298 | fourth 01 | 512 | 8800 0600 |
| 68298 | 129th 01 | 512 | 8801 0000 |
| 83082 | 157th 01 | 512 | 8801 3800 |
| 83610 | second 09 | 128 | 8801 3A00, stop at 13A80, residual 0180 |
| 83754 | last 01 | 4 | 8010 0408, end 0040C, residual zero |
| 83766 | 31 | header only | count 0001, flags 60, chain 00 |

The 81,156 inbound bytes reached 80,888 distinct DMA addresses.
The third block overwrites 224 IPL bytes at 00428–00507 and reuses
40 bytes of Write Break storage at 1FFD8–1FFFF. The final record
overwrites four IPL addresses at 00408–0040B. The loader later
restores the displaced 40 image bytes over 00400–00427 by CPU stores.
At loader exit the bench compares the entire 80,512-byte logical
image (157 × 512 plus 128) with RAM starting at zero, using payload
order independently of the manifest. It also checks the free-storage
clear through 1FE89. A separate shadow memory tracks acknowledged
DMA and expected R5 stores, including CW construction and NCP changes.
The bench compares RAM at every data status and at handoff. It
monitors lane, data, pointer, residual, validity, request timing,
release and status while advancing a single RTL boot.

| Run | Entry fetch | Entry retirement | First 31 header |
|---|---:|---:|---:|
| Fast replay | 1188736 | 1188737 | 1217091 |
| Delayed replay | 3404559 | 3404560 | 3471006 |
| Live RTL | 1188736 | 1188737 | 1217091 |

Indices start at zero. Each full boot has a six-million-clock bound.
The delayed path stalls memory and input and holds replies. Separate
runs withhold the last byte for 500 clocks and assert LOAD with the
third byte of the final Write stalled. The delayed reboot succeeds
on the same bench. In-memory negative tests reject a damaged, missing,
duplicated or reordered late block, a truncated last record and a
substituted 0C at reply offset 327.

### Independent CPU comparison

The original asynchronous capture still supplies 82 synchronized
retirements and the 264-byte IPL memory check. For additional evidence
sim/load_hooks.h runs a separate headless 128 KiB R5 CPU under
build/load-r5. Its software-only channel schedule checks each prepared
CW before supplying that transfer. The RTL receives data solely via
CA2. The generated CPU has the LOR correction documented in
[instruction coverage](instruction-set.md#n16a-relocation-initialization-and-level-3-service).

sim/load_check.h compares 468,914 retirements from the IN 77 observing
each data completion through the releasing OUT 57, excluding variable
poll waits. This overlaps part of the original comparison. Fields
include PC, opcode, level, C/Z, all eight active registers, external
I/O and per-instruction byte stores. The checker verifies the loader's
LR, actual instruction fetch at 13728, retirement of A820 to 1374A
and 13,040 NCP retirements including the final level 3 release.
The schedule establishes instruction results independently of RTL
timing. It does not measure asynchronous R5 adapter latency.

### Live RTL

With docker ps empty, make live-load repeated deterministic replay
and started a fresh disk copy in a network-disabled container.
The bridge uses loopback 37051, bus then tag, device 0660 and the
existing Sense pacing. The same bench compares live input and sends
only accepted RTL responses. The first run is preserved in
build/host/rtl-5q9_grl6/console.log with bench output in
build/loadproof/live.log. After adding the flat image check, a second
run via python3 -B scripts/host/live.py load passed at the same indices.
See build/host/rtl-ptbc8whw/console.log. Both show IST270I and all
326 consecutive releases followed by the 31 header. Removing the
last release from a copy under build/loadproof/missing-final.log
failed check_console at device event 1464.

The test stops before accepting 31. The later R5 snapshot with
INCWAR 5850 and the following 09 are future work. Only software R5
has demonstrated IST093I. Scanner behavior, general interrupt
scheduling and integrated ISE fit and timing remain unverified.

## N16A startup validation

The sample explicitly disables the optional initialization test. See the
PCCU INITEST=NO operand in build/host/ncp/prt/prt00e.txt line 247.
There is no evidence for a successful run of that optional diagnostic.
There **is** an executed hardware presence check. The same listing's
link map places CXFINIT at 13728 (length 318), followed by CXFPTAB at
13A40. Assembler statements 4476–4716 explain both outcomes, independently
of R5. Addresses and data below are hexadecimal, clock indices decimal.

* ROS and the loader precede LR at 1FF0E. The relocation comparison and
  free-space zero check are bench assertions. CXFINIT starts at A820,
  branches to 1374A, initializes channel state, saves registers and runs
  CXFDELAY (500 BCTs at 137BE). This delay is not a storage test.
* The installed flag at 137D0 takes the branch to 137D4. BAL 137DA
  enters CXFPRIOR at 13850 in level 1 group 0, R1=137DE, R2=0,
  R4=13A40, R5=0840, R6=08BE. OUT 40 selects BAR, OUT 79 writes
  0028 (test mode and bypass CCU check stop), OUT 43 writes 4206.
* IN 7D at 1385E reads zero. TRM at 13860 gives C/Z=0/1 and BZL
  at 13862 reaches CXF0001 at 138AE. OUT 79 resets test mode with
  0010. OUT 42 sets the limit to 1. The 64 comparisons at 13926
  follow the table through R4=13A80, R5=08BE. Only BAR 0840 and
  0846 receive priority writes at 138C6. The first path saves 013A41
  at 13A29–13A2B. BR at 1392E returns R7=0. LCR sets C/Z=1/1,
  BZL 137E0 skips CSB1BAD to 137E6. CSB2 is absent in the generated
  configuration, so 137F4 branches to CXFCSBX at 13930. Execution
  continues through 077F4, 0893C, 13966 and 004F8 to the existing
  level 3 release and unaccepted 31 boundary.
* With only csb1_present low, IN returns 1000. TRM gives C/Z=1/0.
  BZL falls through to 13864. OUT 77 clears checks with 4004, OUT 79
  resets test mode. The error walk returns FF, 137E0 falls through
  to 137E2, and AHR 7290 at 137E4 puts CSB1BAD (0040) in R2.
  This verifies the software error indication locally. No host error
  message is claimed. The scheduled R5 comparison stops immediately
  before the changed IN for this run only. Reset and reboot restore
  the complete comparison.

Run `make check` for sim/check.cpp synthetic masked IN/TRM/BZL
vectors, then `make replay-diagnostic` for sim/replay.cpp assertions
on top of replay-load, its stalls, truncated transfer and DMA reset.
The full comparison remains 82 original and 468,914 scheduled steps
using the LOR-corrected CPU. No trace drives execution.

| Event | Fast | Delayed |
|---|---:|---:|
| BAL | 1189895 | 3407248 |
| BZL after TRM | 1189917 | 3407295 |
| Caller accepts | 1191065 | 3409995 |
| 31 header | 1217091 | 3471006 |

The missing-block run diverges intentionally at 1385E and reaches
CSB1BAD at 1190870. Logs under build/startdiag include before and
after for the complete regression and lint, try for development, live
for Hercules and final-ise for the final resource comparison.

## INITEST comparison

Run `make replay-initest` with the private capture at build/initest/test
or set INITEST_CAPTURE to an equivalent directory. scripts/host/initest.py
checks the 05 payload against R5's memory and extracts the first exchange.
sim/initest.cpp checks the first seven reply bytes, all 768 DMA bytes and
all 75 live diagnostic retirements (PC, opcode, level, next PC and
R1/R3/R5/R7) from 00404 through 005DC. Both schedules match. The
subsequent assertions use decoded next PCs, instruction bytes from the
original payload, ordered I/O, memory, flags and registers. No trace
drives the CPU. The first changed diagnostic input relative to the
offline R5 execution is 005F8. No live retirement covers that read.
The first changed socket byte is reply eight.

An additional scratch comparison (build/validity-v2/compare.cpp and
cross.py) checked PC, opcode, level, next PC, C/Z and R1/R3/R5/R7
against both preserved read55 traces. The first 88 records match.
Record 89 differs only in R1 (0121 versus 3121). Fast and delayed RTL
agree on these fields over 231 instructions. The offline traces have
separate input/output banks, including output 55 = 1000 on entry.
RTL starts the test with both valid bits clear after IPL consumption.
The comparison covers architectural fields, not internal bank equality.

| Operation | Fast clock | Delayed clock |
|---|---:|---:|
| 0057E IN 55 → 0121 (R3) | 3771 | 8331 |
| 0059C IN 5C → 0021 | 3782 | 8346 |
| 005EC/005F0 OUT 50/51 ← 0438/0450 | 3820/3825 | 8415/8421 |
| 005F4 OUT 55 ← 3050 | 3830 | 8427 |
| 005F8 515C IN 55 → 3121 (R1, C/Z 1/0) | 3835 | 8433 |
| 005FA D804 → 00600, D884 → 00606 | 3837/3839 | 8435/8438 |
| 00606 D710, 00608 IN 5C → 0021 | 3841/3844 | 8441/8445 |
| 0061A OUT 54 ← 043E, 0061E OUT 57 ← 003E | 3860/3865 | 8469/8475 |
| 0C accepted (captured 0D) | 3866 | 8478 |
| First subsequent IN 76 → 0, OUT 72 ← FF06, IN 77 → 0 | 3908/3922/3927 | 8544/8565/8571 |
| Eighth 0052A A81D → 00510 | 4159 | 8897 |

Level 1 group 0 ends each loop with R0–R7 = 00510 00000 00000
00400 00000 080EF 00000 0002C and C/Z = 0/1. Location 00418 holds
0906. The error save at 00764 retains the bench fill A5A5. CA2
is ready, IRQ clear, flags 3000, control 3050, INCWAR 0438, pointer
00700 and residual 00FE. See [branch analysis](instruction-set.md#initest-validity-branches).
With only the first exchange supplied, eight polls bound the wait
inside a 100,000-clock timeout. Error 14 is bypassed. INITEST completion
is unknown. The captured Sense and repeated IPL followed a different
status, so replay ends before them.

### Preserved baseline

build/validity-v2 contains pre-change rtl, sim, scripts and Makefile,
the before log, the final regression log and the ise log. The original
comparison used the live prefix and final R5 stop registers with no
oracle for intervening retirements. The following describes that build.

The test enters at 00404 A822 to 00428. After status 0D it issues
OUT 79 with 2000 and OUT 70 at 004F2 (7004). Level 1 group 0, R0–R7
004F4 00114 00000 00400 00000 0A0EF 00000 02000, C/Z 1/0.
R5 stops with both displays zero. RTL matches these registers at
clock 3904 fast and 8535 delayed. This verifies a comparison boundary,
not diagnostic success. The testbench ends at OUT 70. Current hardware
ignores it. In the exploratory full-stream replay (build/initest/probe.cpp,
test/fast.log and test/slow.log), execution continued at 004F4.
CA2 rejected the repeat 05 at CW 00438 (8800, capacity 512) at
clock 4057 fast or 6137 with delayed command delivery. No live RTL
activation was attempted past the known mismatch.

SY27-0107-6 vol. 1 PDF page 175 specifies hard stop with IPL required.
The isolated comparison below identifies the failed test independently
of host retry policy.
The regular replay-diagnostic covers CXFPRIOR under INITEST=NO.

## INITEST capture map

All paths below are under build/initest/test. Reconstruct the two
directions from channel.pcap with scripts/host/packets.py streams_for,
using the first 4096 characters of r5.log for port discovery. The
private files bus and reply match those reconstructed streams.
Offsets are decimal, zero-based and half-open. The two device bytes
are included. Addresses, CCWs, counts and statuses are hexadecimal.

| Bus byte range | Observed event | Reply |
|---|---|---|
| [0,42) | Device 0660 then 03, 03, 04, 03, 04 | 0C 0C 02 0C 0C 02 0C |
| [42,50) + [50,818) | 05 count 0300 and first payload | 0D |
| [818,826) | 04 count 0001 | 00 then 0C |
| [826,834) + [834,1602) | 05 count 0300 and identical payload | None captured |

Both payloads match after-05.bin[0x400:0x700]. SHA-256 of either
payload is `926b8bfdc606213263b75232fc51a3a188f0a8d7c69177e8f270ed52a1b3493a`.
The snapshot verifies memory contents, not the number of executions.
The replay target consumes the first 818 bus bytes and eight replies.
Use trace.log for the limited R5 CPU prefix, trace_A.log for CA
activity and r5.log for the stop. fast.steps and slow.steps are
exploratory RTL records, including execution beyond the R5 stop.
They cannot fill gaps in the R5 trace as independent evidence.

## Isolated R5 readback

Run `python3 build/initest/read55/decode.py` from the project root.
The private README describes reproduction. Both offline runs used
73994e8d6b1dd3b20903a7cb4da9fbeb70b84ea4 copied inside a network-isolated
container, loopback selection, adapter debug and CPU logging including
the hard-stop exit. The retry variant adds wait markers and checks
for the stop before resending. Blocking stdin, a file limit and a
30-second timeout bound the simulation. The driver sends captured
commands with separate headers and data and checks replies through
Sense. It supplies no CPU state. Timing is synthetic.

Both runs match all 119 baseline fast and delayed RTL PC, opcode, level and
next-PC records through 004F2, and the 75 live R1/R3/R5/R7 records.
The decoder also checks both original payloads against R5 memory
and every fetched instruction against the initial image. See
read55/verified.txt and retry/verified.txt for flags and stores.
At 005F6 R5=080FF so mask 10 is clear. IN 55 loads R1=00121
with C/Z 1/0. BB tests the register directly and falls through.
R5 becomes 0A0FF at 0058C and 0A0EF at 00610. The store at 0058E
changes 00764 from zero to 0114. After release 00620 branches with
C/Z 0/1 to 0064E and 004DE copies the reloaded word to 00418.
Both runs end at the live stop state. These independent executions
extend the evidence without extending the original live log.

### Synthetic validity probe

Run `make check-validity` without private inputs. The pin test sends
768 synthetic bytes under 05 with an unchained 1022-byte CW, leaves
254 bytes and checks the pending selected stop. It reads back 0438
and 0450, clearing prior validity before the three variant masks.
The 3050 case has no extra clear.

| OUT 55 | IN 55 immediately through +64 clocks | Predicted BB destination |
|---|---|---|
| 0050 | 0121 | 005FC |
| 1050 | 1121 | 005FC |
| 2050 | 2121 | 00602 |
| 3050 | 3121 | 00606 |

Additional checks cover sequential sets, zero set, selective clears,
release and acceptance, full-width addresses, implicit IPL arming,
stalled fetch, simultaneous set and consumption, and LOAD during DMA.
The chained first CW retains both bits. Software can clear both while
the chain continues, then rearm before the terminal high half consumes
only inbound validity. Mid-transfer samples check model pins only.
`make check-ca2` also verifies that outbound validity alone cannot
start Write Break. Normal replay checks validity before fetch and after
rearm against the service sequence. The 82 synchronized comparisons,
468,914 scheduled retirements and command 31 clocks remain unchanged.

## YES continuation

Run `make replay-initest-next check-validity`. The original
replay-initest still stops on poll eight. The additional replay-initest-03
uses INITEST_NEXT_CAPTURE (build/host/rtl-jsi7du7k). The final stage
also needs INITEST_CSW_CAPTURE (build/host/rtl-q460j4iv).
scripts/host/initest_next.py checks ordered reply offsets, Sense pacing,
the IPL image, the chained command, consecutive Hercules events, the
guest CSW and both Write dumps against the [wire logs](hercules.md#yes-continuation).
Header bytes 1–3 can vary. The second run independently repeats the
first exchange. No R5 traffic after IPL status is used.

| Event | Fast | Delayed |
|---|---:|---:|
| Eighth poll | 4159 | 8897 |
| Accept 03 | 4160 | 8898 |
| Accept 0C and release | 4161 | 8905 |
| Accept 01 | 4162 | 8906 |
| Read 00438 / 0043A | 4164 / 4166 | 8911 / 8917 |
| Write IRQ | 5337 | 12100 |

Command delivery immediately after poll eight and after NOP release
is a bench schedule. Wall time between guest commands is independent.
The CW 8800 0700 consumes inbound validity. Replay checks every lane,
address, residual and byte through 008FF, including the former A5A5
fill at 00764. The IRQ edge has INCWAR 0043C, pointer 00900, residual
zero, flags 1100 and control 1050. The live bridge stopped before
accepting Write into RTL. Service, status and diagnostic completion
are unverified. No RTL or routed measurements changed.

### YES Write service and diagnostic probes

Run `make replay-initest-service replay-initest-chain replay-initest-second`.
Each mode preserves the earlier poll, chained 03 and IRQ targets.
The first Write is serviced in level 1 by polling. IN 77 sees 0008
at 5367/12138. IN 55 reads 1100, IN 5C reads 4020, IN 59 reads
00900 and IN 52 reads zero. OUT 50/51 restore 00438/00450. OUT 55
writes 3050, IN 55 reads 3100. OUT 54 supplies 043E. At OUT 57
(003E) R0–R7 are 00620 04020 00000 00400 00000 080FF 00000 0003E,
C/Z 0/1. The original 512 bytes match at IRQ. At release only
0075E differs, now 04. INCWAR is 00438, residual zero and flags 3000.

| Reply accepted, zero-based | Fast | Delayed | Bus end |
|---|---:|---:|---:|
| Write 1 | 5524 | 12377 | 1346 |
| chained 03 | 5526 | 12384 | 1354 |
| Write 2 | 6875 | 15842 | 1874 |
| chained 03 | 6877 | 15849 | 1882 |
| Write 3 | 8226 | 19314 | 2402 |
| chained 03 | 8228 | 19321 | 2410 |
| Write 4 | 9577 | 22779 | 2930 |
| chained 03 | 9579 | 22786 | 2938 |

`make check-initest-slice` is private and isolated. Two relative
branches outside the first captured block enter 00828. The bench
checks R2 and C/Z at each BZL and reaches 0089E. Eight separate
reset runs enter the BZLs directly with Z clear to exercise each
fall-through, validating the eight 7004 addresses and stopped IARs
in both timing modes. These probes cannot establish diagnostic entry,
loader relocation, or completion of level 1. The live replay observer
reports an indexed candidate or unknown on OUT 70. Its C/Z values
are stop-time values, distinct from expected flags at the check.

Public `make check` includes the delayed OUT 70 handshake, hard stop,
software and external bypass, priority and reset vectors, and IN 70
for 64, 128 and 256 KiB. CA2 Writes test held lanes crossing 0FFFF,
1FFFF and 3FFFF and wrapping to zero on the 18-bit bus.

### Extended YES from LOAD

Run `make check-initest-handoff check-initest-slice` with the preserved
private profiles. Earlier stops remain independently runnable. The
handoff target compares the next guest payload against the NO load.
The section E checkpoint ends after its first Write. The extended
checkpoint ends after its last 09. The YES target continues with the
last chained 03 and runs the original software until the loader rearms.

| Event | Fast | Delayed |
|---|---:|---:|
| L2 group 0 PC 00080 | 8021833 | 12934402 |
| L3 group 1 PC 00100 | 10746337 | 17044204 |
| L4 group 2 PC 00180 | 13471277 | 21154660 |
| L5 group 3 PC 02E3A | 19534582 | 30458164 |
| L1 return to loader | 24859705 | 38456506 |
| INCWAR 00438, CW 8803 FE88 | 24860003 | 38456994 |

The bench checks the first retired PC, R1–R7 seeded from 0114, 0194,
1114 and 1194 respectively in steps of hex 10, except for R3 loaded
on entry to L5. C/Z is 00 at the first three checkpoints and 10
after that LH. It checks I/O suppression, L1 entry and the final
display, IAR and readiness. No R5 retirement equivalence is inferred
for this path. R5 took the separate 0D retry.

### NO assignment and activation

`make replay-assign` keeps the uninterrupted load proof through 8C.
It checks the selection, L3 group 1 supervisor I/O sequence and EXIT,
the 9139/3792 CW at 5850, each of 22 lane writes to 13792–137A7,
INCWAR 5854 and remaining count 0038. Validity stays set. The NCP
listing in prt00e.txt around lines 42663–42718 explains OUT 50 at
07090, OUT 55 at 07098 and subsequent IN 50/52. OUT 7D requests L4.
The clocks below count reply handshakes. The delayed assignment run
includes a truncated reset trial, with a different RNG history from
the separate load reset trials.

| Event | Fast | Delayed |
|---|---:|---:|
| 31 status 0C | 1218655 | 3480793 |
| 09 status 4C | 1219534 | 3483075 |
| 03 status 0C | 1219536 | 3483082 |
| 32 status 0C in assign | 1219974 | 3484188 |
| 32 status 0C in activate | 1222508 | 3490348 |
| Read 48 bytes 0C | 1222612 | 3490712 |
| Read 51 bytes 0D | 1222857 | 3491419 |
| Tag 80 | 1227315 | 3502206 |
| Read 42 bytes 0D | 1228445 | 3505160 |
| Tag 80 | 1236503 | 3524872 |
| Next Read header 83961 | 1237556 | 3527568 |

`make replay-activate` allows dispatch before the first 32 and later
51 by waiting for 16 quiet clocks. It supplies interval pulses after
64 idle clocks while waiting for Attention. This compresses idle time
and does not reproduce wall-clock device timing. The 156 bus reply
bytes after offset 328 and two tag bytes match R5. The scheduled CPU
comparison still ends at load release. `build/ipl/Vipl probe-activation`
continues comparison and currently fails at clock 1237608, byte 179
of the reply suffix (absolute 507). The fourth Read includes part of
the outbound CW area. At 04C4C RTL has 5041 where R5 has 4041.
The extra chain changes the following status. Investigate the 09
timestamp request, interval service and the next queued output before
extending acceptance. The old load exception footer reports its own
bus cursor 83774, separate from the continuation cursor.

### Fourth Read queue trace, 2026-12-24

Run `make replay-activate` then `build/ipl/Vipl probe-activation`.
The probe logs accepted memory transactions and interval ticks without
changing the replay schedule. See build/wrap26/probe. In fast phase 14
L4 at 074FC sets the queue head at 04BA0 to 1383C by clock 1232289.
Between ticks 1232797 and 1235935, L5 at 0E260 starts writing the
second payload at 13B86 (1234352). L4 at 07508 writes link 4EDE at
13842 (1235518). At 1237099 L3 at 074EA advances the head to 13B78.
07372 reads that head before reaching an empty queue on the next pass.
07426 writes the chained high byte at 04C4C and 04C54. Only the latter
is finalized by 07436 at 1237517. The DMA read at 1237607 thus already
sees 5041. The next clock fails at suffix 179 as before. R5 trace_A.log
shows terminal 4041 384A. Compare the dispatch leading to 0E260 and
the enqueue at 07508 against R5 before changing timer or channel logic.
The timing cause remains unverified. No new guest was started.

### Fourth Read fix and sixth Read boundary, 2026-12-24

The earlier 83961 stop is still checked inside `make replay-activate`.
The original probe failure is in build/x403/probe. The cause was a
second level 3 interrupt for Attention after software had released PCI.
IN 55 returned 2201 at 1227292. Neither Active nor PCI was set.
The channel supervisor (prt00e.txt statements 276–287) takes its
spurious interrupt path via 06FCA and CXCCRTRS. The MDR builder
at 002E0 stores malfunction 0502 in the first level 3 check record.

A bounded scratch copy of the scheduled R5 CPU in build/x403
continued from LOAD with local command events, accepted Write data,
CW advancement and idle timer requests. No guest or trace drove RTL.
This is a CPU experiment with modeled CA events, separate from the
original threaded R5 capture. With the extra interrupt, idle.log
shows waits at steps 475890 and 477056 corresponding to phase 14
ticks 1232797 and 1235935. The timer routine tests CXTCRP at 05AA8,
sets the trigger bit at 099EE and dispatches CXQERT via 099F0–099F2.
CXDIERT at 0A9C0 and CXDKRGN at 0E260 build the error transfer.
At step 476918 L4 07508 links the second buffer. At 477487 L3
074EA advances to 13B78. The resulting CW starts 5041. Adding
50 pre-assignment ticks and a later gap (paced.log), or delaying
the command until after service (deferred.log), still gave 5041.
Removing the duplicate request in the latter experiment gives
one dequeue to zero at 476322 and 4041 (log). The scratch helper
used a 750000-step bound. The scheduled RTL comparison still ends
at load release, 468914 retirements.

GC30-3004-6 OUT 55 bit 0.6 specifies presenting Attention once the
L3 request is reset. R5 exec_attn and exec_pci use separate threads
of execution from the CPU and cannot establish a second CPU entry
from a register snapshot. The standalone test holds tag ready low
for four cycles and checks stable 80 without DMA, IRQ or selection.
The integrated test now sees ticks 1232563/1233025, one dequeue
to zero at 1233960 and terminal CW 4041 384A. The 44-byte fourth
Read matches through status 0D at 1234419 fast or 3519734 delayed.
Both release with residual zero, control 2000, INCWAR 585C and
next 51 count 0001 at offset 83969 (1234440 or 3519755).

Run `build/ipl/Vipl probe-activation` separately. It passes the
fifth Read and fails on the sixth at clock 1274274, suffix byte
277 (absolute 605), actual 40 expected 50. Phase 24 has 54 interval
pulses. At 1273972 L3 dequeues 13BD4 to zero. At 1274161 PC 07436
finalizes 04C4C as 40AD instead of captured 50AD. R5 chains to
another Read. Earlier, ABAR 0846 selects interface 023. OUT 46
0038 at 1242305 should load SDF bits 24–33, followed by OUT 45
0001 at 1242313. Neither operation is implemented. IN 45 at
1253458 returns zero. Investigate scanner service and dispatch
before attributing the missing buffer to the timer. See
build/x403/probe-final. The old exception footer still reports
the outer loader cursor.

### Sixth Read turnaround and tenth Read release, 2026-12-24

Evidence in build/read6 starts with pre and red (1274274, suffix
277). The scanner alone still gives 40 instead of 50 at 1274401
(trial). The old bridge issued 32 one clock after Attention, so L3
ran before L4 could finish dispatch. The reference pcap has 283 us
between Attention and 32 at 84072, and 244 us before 52 at 84138
(time.py). Replay models host turnaround by requiring 16 quiet clocks
before 32/52, as for the original assignment 32. This is a scheduling
assumption, not measured line timing. It uses no queue or PC feedback.
Interval pulses still only compress idle waits for Attention.

In probe-final, the fifth Read has a single buffer. L4 074FC enqueues
13898 at 1237943 and L3 074EA empties the queue at 1238933. R5
trace_A.log agrees on 4041 38A6. In phase 24, after OUT 46 at
1242427, L2 IN 40 gets 0846 at 1242476. L2 sets Monitor DSR and
L3 096C8 sees 020E at 1253647. After Disable, L2 takes 0846 again
at 1254288 and 096C8 sees 000E at 1268440. There are 54 ticks.
L4 enqueues 13BD4 at 1273608. Attention at 1273769 now leaves time
for L4 07508 to store 4E3D at 13BDA at 1275201 before 32 at
1276204. L3 074EA advances to 138F4 at 1276624 and to zero at
1276851. The chained 50AD 3BE2 survives while 07436 finalizes
4051 3902. Both match R5. The same service path on 0840 produces
50D5 3C9A and 4051 395E. No CPU comparison beyond load release.

| Read | bytes | status | fast | delayed |
|---|---:|---|---:|---:|
| 4 | 44 | 0D | 1234453 | 3519762 |
| 5 | 44 | 0D | 1239392 | 3531963 |
| 6 | 71 | 0C | 1277230 | 3619876 |
| 7 | 48 | 0D | 1277469 | 3620541 |
| 8 | 81 | 0C | 1314351 | 3706396 |
| 9 | 48 | 0D | 1314590 | 3707082 |
| 10 | 44 | 0D | 1320512 | 3721530 |

After make replay-activate, 51 at 84223 is checked before acceptance
at 1320533/3721555. INCWAR is 586C, control 2000, residual zero.
Run build/ipl/Vipl probe-activation separately. Read 11 at 84273
fails at 1358179, phase 42, suffix 586 (absolute 914), actual 50,
expected 40. The probe reports the inner bus cursor after the header.
Phase 41 queues 13D44 then 13A08. The second activation attempt on
0840 still sees idle modem leads and 50D5 instead of terminal 4041
3A16. Compare R5 line 20 peer timing before implementing DSR/DCD.

### Line 20 peer and Read 11, 2026-12-24

The original probe in build/peer11/probe reproduced suffix 586 at
1358179. See [R5 chronology](hercules.md#r5-line-20-retry-after-n16a-activation).
Run make replay-peer for the connected retry from uninterrupted NO LOAD.
The independent CPU comparison still ends at load release. No peer
is present until the verified 51 header after the tenth Read. Public
make check-adapters exercises 68 reads with CSB1 absent and all four
DCD/DSR combinations with CSB1 present, including reset between runs,
line 23 isolation and delayed memory.

In build/peer11/final, the tenth boundary remains 1320533/3721555.
Fast L2 reads 0840 then 4020 after Set Mode, writes 4202 at 1323770
and receives a second 0840 with 4A20 at 1323850 (delayed 3729500).
L3 writes EE84 at 1324138. Attention at 1328262 precedes 52 and
Read 11. CW 4041 3A16 returns 44 bytes with 0D at 1329170/3742383.
Release and the next 31 header at 84281 pass at 1329171/3742384
with 608 post-load reply bytes, seven tags, INCWAR 5870, control
2000 and zero residual. The full before/after lists, extra checks
and lint passed in pre and final.

Run build/ipl/Vipl probe-activation separately for Read 12 at 84331.
In probe-final, phase 47 at 1368985, byte 671 (absolute 999) is F4
instead of E8. The cursor is 84339. CW 50AD 3D52 matches trace_A.log.
Read-only scratch instrumentation in stores, reads, field and cause
locates the difference before DMA. L3 04250 writes 06F4 to 05882
at 1360167 after 03636 branches to 0424E. L3 041B2 stores the
same value again. L5 0A6B6 reads it and 0A6B8 copies it to 13D70
at 1363718. The first disconnected attempt also stored 06F4 at
1269055 and matched. Investigate why the later line 23 report in
R5 contains 06E8. Keep the comparison byte-exact.

### Line 23 adapter check and capture end (2026-12-24)

Run `make replay-line23` from uninterrupted NO LOAD. This is an
**injected scanner outage**. The preserved live RTL stop is still
Read 10. Normal scanner operation still diverges at Read 12.
The independent CPU comparison ends at load release. No retirement
trace, deposited data or forced IRQ supplies the continuation.

The CMDC listing in prt00e.txt explains the distinction. CONNECT
(statement 8891) presets the adapter check in CCBCMPCD for a missing
Set Mode interrupt. L3 037AC writes E8 at 058B5, then 037CC issues
PCF 1. On the first attempt L2 reads 0846 at 1242476 and 03742
changes the code to F4 at 1242514 before 03752 requests PCF 2.
Without DCD the modem wait expires. L3 097DA reads F4, ENABABND
03816 saves it in CCBBCC at 058AE, then Disable runs. FLGDERR
03642 restores that byte into R5 low. The path through 03636,
0424E and 04250 saves 06F4 at 05882 at 1269055. See listing
statements 8970, 8490 and 5369. L5 copies this status to 13D70.

The retry presets E8 at 1332174. With ordinary scanning and no
carrier L2 reads 0846 at 1332248 and overwrites E8 at 1332286.
That is the first identified state change explaining suffix 671
at 1368985. With carrier and DSR following DTR, L2 instead receives
4020 then 4A20 and the reply already differs at suffix 635
(40 versus 50). See build/line23/controls and the
[R5 limits](hercules.md#line-23-retry-and-end-of-capture).

The outage case enables both carriers after Read 10 and inhibits
new scanner completions after Read 11. DTR on 23 stays low. L3
097DA reads E8 after 23 idle ticks and 9C after 54. At 1344553
03816 saves E8, 03642 reads it at 1360012 and 04250 stores 06E8
at 1360051/3813239. There are 56 ticks before Attention, the same
fast count as the original failed retry. Separate scratch runs
also match with carrier absent throughout the outage and with
scanner service restored after tick 25, after the abort status
was saved. The bytes cannot establish the exact outage duration.

| Post-load event | Fast | Delayed |
| --- | ---: | ---: |
| Read 12, 71 bytes, 0C, CW 50AD 3D52 | 1368892 | 3835448 |
| Read 13, 48 bytes, 0D, CW 4051 3A72 | 1369131 | 3836127 |
| 51 then 09 count 0015, 0C | 1371513 | 3842119 |
| 03, Attention, 52 then Read 14, 44 bytes, 0D | 1375459 | 3851919 |
| 31, 09 count 0012 then 03 released | 1376497 | 3854509 |
| Tenth Attention accepted | 1402014 | 3913092 |

Inbound A139 3ACE at 05874 clears validity. The 21-byte Write
ends at pointer 13AE3 with 0039 remaining. Clearing zero override
before the stop IRQ gives IN 55 = 0161. Leaving it asserted gave
4161 and status 00 at suffix 734. The next 31 sets INCWAR back to
5850. The final Write uses 9139 3DAE. At 1402015/3913093 the
bench verifies 785 post-load reply bytes, ten tags, INCWAR 5854,
control 2000 and residual 003C. Input ends at 84450.
