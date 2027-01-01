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
| Preloaded | 479 | 1150 | 649 |
| RTL LOAD | 479 | 1662 | 649 |
| Repeat LOAD, random delays | 479 | 6310 | 649 |
| Repeat LOAD, random delays and channel request | 485 | 6341 | 655 |

The testbench also checks the machine cycle sequence for every mnemonic against the IBM charts independently of R5. The 479-instruction path takes 479 I1, 78 I2 and 10 I3 cycles, plus 512 CS1 cycles with RTL LOAD. The event run adds six I1 cycles. Counts stay fixed as memory latency changes. The clocks column counts FPGA clocks.

Each RTL LOAD starts with all 512 RAM bytes inverted relative to ROS and checks each copied byte, address and lane. Remaining RAM persists across runs. Random delays use MT19937 seeded with 3705 and add 0–8 cycles per transaction. A separate invalid-opcode test expects a fault at X'10' for 0000. The baseline uses 479 instruction reads, six LH reads, 62 two-transaction STHs and ten four-transaction STs. Each store word now has a preceding read. The harness verifies that the high byte rewritten by ST in I3 is preserved and compares the other three bytes against R5. Clock counts in older replay sections predate this change.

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
    verilator --lint-only --top-module ipl rtl/*.v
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

### Line 23 pending status in stock R5

[Isolated runs](hercules.md#isolated-r5-line-23-reproduction) overturn
the missing-interrupt hypothesis for stock R5. The previous section
still describes the RTL injection. In the stock reproduction E8
**does not survive at 058B5**. The first attempt gets Set Mode service,
03742 writes F4, and 03816 saves F4 at 058AE. The retry never executes
037AC. See build/setmode/bothLOR/events and the CMDC and timer listings
in the preserved assembly output.

| Point | Stock R5 | RTL and selector-corrected behavior |
| --- | --- | --- |
| First Disable, L2 036AA | 05F8 shifts 036AC to 01B56, stale Rfld=0 skips flag update, C stays 1 | Destination R5, even source, C becomes 0 |
| 036AC BCL | Taken to 036BA DTRCKMD, 036CE restores F4 and 036D4 writes it | Falls through 036AE, 036B4 writes disconnected 9C |
| Ending status | Timer 097FA writes E8 into CCBEND1 low at 058B7 | Disconnected 9C available for next command |
| Retry 03680/03682 | R5 low E8 fails comparison with 9C, 03684 branches to INITDISC | Equal, branch to 0368C DDECODE and on to CONNECT |

This is the stale [LOR selector](instruction-set.md) already corrected
in the generated load comparator. CMDC statements 8591–8596 test the
low bit of the L2 entry via the IAR. The mistaken DTR path changes the
timer command (8609–8613). Timer statements 3951 and 3954 generate
adapter check E8. 03D60 loads ending status, 03D64 clears it, 035EE
puts it back. The first report still uses saved F4 at 03642. On retry
03D80 clears the pending word with E8 already in R5. Statements
8548–8550 therefore force another disconnect. 03592 stores 9C at
058B5, 035A0 requests PCF F, and the same LOR error recurs. 097FA
again sets E8 at 058B7. 035FE XORs E8 with 9C to get 74, 0363A adds
the 06 status bits and 03606 reverses the XOR. 04250 writes 06E8
at 05882 while 058AE still holds F4. The injected replay instead
requires 058AE to hold E8 for this report.

The first demonstrated flag divergence in this sequence is the
first Disable on 23, before Read 10. The normal connected RTL control
fails at response offset 635 (40 versus 50) with 0, 29 or 1592 extra
idle ticks inserted **after Read 11** in build/setmode/gap{0,29,1592}.
These are sensitivity tests, not a reconstruction of host timing.
Without carrier the earlier control fails at 671. Keep both separate
from the outage regression. No evidence supports suppressing service
or emulating the stale selector in hardware.

The public CCU vector checks LOR R5,R0 with carry initially set and
the following BCL. Activation checks the two Disable stores, LOR
flags and the retry branch on uninterrupted LOAD. The full required
suite and lint passed before and after the bench changes in
build/setmode/pre and final. Read 11 remains 1329171/3742384 and
the injected final Attention remains 1402015/3913093. No RTL changed,
so the previous integrated block RAM route remains applicable.

### Healthy connected Read 12, 2026-12-24

Run `make replay-connected`. Both variants start at LOAD, end CPU
comparison at load release, check the unchanged host prefix and
stop after the status handshake at bus offset 84339. Expected bytes
come from Read 11 with the two changes measured in
[corrected R5](hercules.md#corrected-r5-terminal-read-12-2026-12-24).
All 44 bytes and 0D match. At release the bench requires 657 reply
bytes, eight tags, INCWAR 5874, control 2000, zero residual and both
DTRs high. The original outage replay retains the chained response.

| DSR model | Read 11 fast / stalled | Read 12 fast / stalled | L2 services 20 / 23 on retry |
|---|---|---|---|
| Follows DTR | 1329171 / 3742384 | 1337856 / 3763713 | 2 / 2 |
| After fifth IN 44 per line | 1329381 / 3742867 | 1338198 / 3764497 | 6 / 5 |

The delay is a controlled input, independent of R5 wall time.
In both variants IN 40 selects 0840 on 20 and 0846 on 23.
IN 44 reads 4020 then 4A20. With immediate DSR the PCF 2 completion
advances to 4. With delayed DSR, NCP clears PCF after accepting
carrier and programs 4 at 038AE or 037FE. Before the RTL change
these writes produced no service even with DSR held low (scratch
d25). The reply alone could not detect the missing service.

In late-dsr, 20 returns four more 4A00 snapshots. PCF 4 falls back
to 2, then L2 writes 5 at 01050 after PCF 2 service. PCF 5 falls
back again and PCF 2 samples high DSR. On 23 there are three more
4A20 snapshots. L2 writes 5 at 025C2 after each monitor request.
Raising DSR after the fifth snapshot leaves 5 quiet. The independent
public adapter sweep checks PCF 2, 4 and 5 on each line with all
four lead combinations, both memory timings and an absent-CSB case.

The full before/after suite and lint passed (build/read12/pre and
post). The single integrated block RAM ROS route controller-real-0sb28y35
used 1273 slices, 3885 LUTs, 1127 registers and two RAMB8BWERs.
Minimum period was 16.092 ns with zero timing errors. Staged sources
and effective ROS matched (build/read12/audit).

### Connected live checks, 2026-12-24

The connected input now ends exactly at 84339. Its suffix starts at
83774 because the first 31 header is already in the LOAD input.
The previous buffer held eight extra unused bytes. The live bench
consumes the real header at 84223 before issuing the retry. Only
live-activate skips it and returns there. CPU comparison ends at
load release. The connected run keeps scanner_run high throughout.

In build/live12/run the 31 boundary was 1217091. Read 10, 11 and 12
released at 1320541, 1329179 and 1337864. These are eight clocks
later than fast replay by Read 10. The wire checker verifies 657
post-load bytes and eight Attention offsets, including 890 and 939
in the full reply stream. Console checks include consecutive device
events through release and ordered VTAM messages for both retries.

| Line | IN 40 owner and clocks | IN 44 clocks |
|---|---|---|
| 20 | 0840 at 1323713 and 1323843 | 1323719 and 1323849 |
| 23 | 0846 at 1332256 and 1332373 | 1332262 and 1332379 |

Both owners saw 4020 then 4A20 with DSR high on every sample.
The immediate and delayed offline clocks and L2 counts above held.

The full suite including lint passed in build/live12/pre and post2.
The first post run failed linking check-validity after a missing
Vca2 archive dependency file. The unchanged target passed on rerun.
No RTL changed in this step, so the read12 route remains applicable.

## INACT selection from LOAD, 2026-12-24

`make replay-select23` retains the passive checkpoint and appends
only the eight-byte selection observed in rtl-d7uky1_l. The live
bench compares all fields except the three unset address bytes.
The stock continuation is truncated at 84339 before this append.
Each row starts with LOAD and ends CPU comparison at load release.
The scanner runs continuously. The existing L2 checks require 0840
for 20 and 0846 for 23, including the low DSR samples in late mode.

| DSR | Memory stalls | Read 12 release | Accept 51 | Release 51 |
|---|---|---:|---:|---:|
| Immediate | No | 1337856 | 1337876 | 1338052 |
| Immediate | Yes | 3763713 | 3763736 | 3764175 |
| Late | No | 1338198 | 1338218 | 1338394 |
| Late | Yes | 3764497 | 3764519 | 3764938 |

L3 reads 7F and 77, writes 0008 to 57 and reads 2101, 0008
and 5100 from 55, 5C and 5A. PC 07090 sets INCWAR to 5874.
OUT 55, 54 and 57 supply 2000, 0400 and 0018. Selection returns
0C alone, with zero residual, no DMA, 658 post-load reply bytes
and eight tags in total. See build/inact51/test.

Live rtl-fn33dzhe repeated the L2 clocks and high DSR values in
the preceding table for build/live12/run. Read 12 released at
1337864. Selection ran from 1337884 to release at 1338060.
[Console and next input](hercules.md#l16a23-inactivation-selection-2026-12-24)
agree through the 18-byte transfer to the socket. The checker
compares the next header with the console. Payload length was
verified separately. Copies with a changed 51 count, missing lock
release or changed 09 count were rejected (build/inact51/negative).
Full baseline and final suites with lint passed in build/inact51/pre
and post, including replay-select23 in post. No RTL changed.

## L16A23 INACT write from LOAD, 2026-12-24

`make replay-write23` retains replay-select23 and checks the wire
and console of rtl-fn33dzhe. It extracts only [84347,84373) into
ignored build/inact23.bus. The 09 header has 60 40 and count 0012.
The checker pins the digest of [84355,84373) and ignores the three
unset address bytes. In build/inact09/negative, changing the opcode,
flags, count or any payload byte and truncating the frame failed.

Each run starts from LOAD. The independent CPU comparison ends at
load release. The connected prefix keeps scanner_run high, checks
L2 owners 0840 then 0846 and samples DSR. Late DSR rises after five
IN 44 reads per line. Both leads remain up at 09 release. No stock
chained Read enters this path.

| DSR | Stalls | Accept 09 | Release 09 |
|---|---|---:|---:|
| Immediate | No | 1338052 | 1340232 |
| Immediate | Yes | 3764175 | 3769698 |
| Late | No | 1338394 | 1340574 |
| Late | Yes | 3764938 | 3770475 |

At 05874 the CW A139/3ACE supplies 78 bytes of capacity. The bench
checks both fetches, all 18 DMA lanes, addresses and residuals, and
memory [13ACE,13AE0) at L3 interrupt service. After IN 7F, IN 77
and OUT 57, IN 55 reads 0161 with zero override cleared. IN 5C,
50 and 52 return 0220, 5878 and 003C. OUT 54 and 57 supply 0400
and 001A. Status 0C alone brings the post-load totals to 659 bus
bytes and eight tags. Control is zero at release. See build/inact09/test.

The full suites and lint passed in build/inact09/pre and post,
including replay-select23 in both and replay-write23 in post.
Only the bench and host tooling changed for this step. No RTL
change or new route. See [live results](hercules.md#l16a23-inact-write-2026-12-24).

## L16A23 INACT 03 from LOAD, 2026-12-24

Run `make replay-noop23` with the replay-write23 prerequisites and
build/host/rtl-0kscvo75/{wire,console.log}. The extractor checks the
prior replies, tags, console releases and 09 payload before taking
[84373,84381) into ignored build/noop23.bus. The opcode is 03, the
two fields after the unset address are 00 40 and the count is 0001.
The preceding 09 memory comparison ends at 84373. The connected
prefix ends Read 12 at 0D and excludes the stock chained Read.
CPU comparison ends at load release. scanner_run stays high.

| DSR | Stalls | Accept 03 | Release 03 | Release Attention |
|---|---|---:|---:|---:|
| Immediate | No | 1340232 | 1340234 | 1362703 |
| Immediate | Yes | 3769698 | 3769705 | 3821883 |
| Late | No | 1340574 | 1340576 | 1363045 |
| Late | Yes | 3770475 | 3770482 | 3822639 |

03 returns only 0C. There is no DMA. INCWAR 5878, pointer 13AE0
and residual 003C survive both releases. Post-load bus bytes stay
at 660 while tags advance from eight to nine. After the activation
owners 0840 and 0846, the Disable service reads 0846 on L2 IN 40
and 41FE on IN 44. DSR stays high on 20. DTR and simulated DSR
are low on 23. At 036AA the LOR clears carry and zero. The store
at 036B4 leaves 9C at 058B5. L2 writes 41FE to 44. L3 OUT 57
0088 precedes IN 77 0008, IN 55 0801, OUT 55 0200 and OUT 57
0018. The adapter sends tag 80 and clears control on release.
See build/inact03/test. Stock R5 at 036AA and the scanner outage
through 84450 remain separate experiments.

Full suites and lint passed in build/inact03/pre and post, including
replay-select23 and replay-write23 in both and replay-noop23 in post.
In build/inact03/negative, truncated or altered 03 fields, changed
status or tag, and missing Attention or tag release failed validation.
Only bench and host tooling changed for this step. No RTL change or route.

## L16A23 INACT 52 from LOAD, 2026-12-24

Run `make replay-select52` with the replay-noop23 prerequisites and
build/host/rtl-1i8eej8c/{wire,console.log}. The extractor checks the
preceding replies, Attention offsets and Hercules events, requires
84389 input bytes and copies only [84381,84389) to build/select52.bus.
The header is 52 with fields 60 00 and count 0001. Live comparison
ignores the three unused address bytes. The connected input ends
Read 12 at 84339 before appending the INACT commands.

| DSR | Stalls | Accept 52 | Release 52 |
|---|---|---:|---:|
| Immediate | No | 1362722 | 1363379 |
| Immediate | Yes | 3821907 | 3823570 |
| Late | No | 1363064 | 1363721 |
| Late | Yes | 3822661 | 3824340 |

Each run starts at LOAD. CPU comparison ends at load release.
scanner_run remains high. L2 owners 0840 and 0846 serve the retries.
The Disable reads 0846 and 41FE with line 23 DSR low. Line 20 DSR
stays high and line 23 DTR and DSR stay low through 52 release.

After Attention, L3 reads 7F=0000 and 77=0008, writes 57=0008,
then reads 55=0101, 5C=0008 and 5A=5200. OUT 7E and 7F each carry
0030. OUT 51 sets OUTCWAR to 4C48 and OUT 55 sets control to 1000.
OUT 54=0400 and OUT 57=0018 produce status 0C without DMA. INCWAR
5878, pointer 13AE0 and residual 003C survive. The post-load totals
are 661 bus bytes and nine tags. See build/inact52/test and negative.
Truncated or altered command, flags or count and missing tag release,
CCW or send events failed validation. Stock R5 at 036AA and the
injected outage through 84450 remain separate.

Full suites and lint passed in build/inact52/pre and post. Both
included replay-select23, replay-write23 and replay-noop23. Post
also included replay-select52. No RTL change or route.

## L16A23 INACT Read from LOAD, 2026-12-24

`make replay-read02` validates rtl-o2fm0ro1 through 52 release and
extracts only [84389,84397), 02 with fields 60 40 and count 0FB0.
The connected path truncates the stock input at 84339. The earlier
stock R5 divergence at 036AA and injected outage through 84450 remain
separate. CPU comparison ends at LOAD release. The scanner stays on.
L2 checks cover 0840 and 0846 on retry and 0846 with 41FE on Disable.
Line 20 retains DSR while line 23 DTR and DSR remain low through Read.

| DSR | Stalls | Accept 02 | Release 02 |
|---|---|---:|---:|
| Immediate | No | 1363379 | 1363611 |
| Immediate | Yes | 3823570 | 3824228 |
| Late | No | 1363721 | 1363953 |
| Late | Yes | 3824340 | 3825005 |

The 48 DMA reads include CW 1070/4C35 at 4C48, 28 bytes starting
on the odd lane, CW 4041/3ACE at 4C4C and 16 bytes at 13ACE.
The replay checks addresses, lanes, residuals and every response.
The expected report comes from the Read 12 template with changes at
zero-based indices 26, 35 and 43 observed in the offline RTL probe.
This is a regression expectation, with live VTAM providing the independent
check. L3 reads 7F=0000 and 77=0008, writes 57=0008, reads 55=0101,
5C=2080 and 51=4C50, then writes 54=0500 and 57=0018. Terminal 0D
leaves INCWAR 5878, pointer 13ADE, zero control and residual, 706
post-load bus bytes and nine tags.

See build/inact02/test and negative for the four runs and rejection of
truncated or altered headers and missing Hercules events. Full suites
and lint passed in pre and post including replay-select23, replay-write23,
replay-noop23 and replay-select52. Post adds replay-read02. No RTL
changed, so no route was run.

## L16A23 ACT selection from LOAD, 2026-12-24

`make replay-act31` validates the console and wire of rtl-9pl99qj7,
then extracts only [84397,84405). The three unset address bytes are
ignored. This is the connected prefix through the INACT report, with
no stock chained Read. CPU comparison ends at LOAD release. The
scanner runs throughout, with existing L2 owner checks for 0840 and
0846, including Disable on 0846 with ICW 41FE. After the Read,
wait for 16 quiet clocks before selection, without interval ticks.

| DSR | Memory stalls | Accept 31 | Release 0C |
| --- | --- | ---: | ---: |
| Immediate | No | 1363631 | 1363803 |
| Immediate | Yes | 3824254 | 3824669 |
| Late | No | 1363973 | 1364145 |
| Late | Yes | 3825034 | 3825467 |

L3 reads 7F=0000 and 77=0008, writes 57=0008, reads 55=0101,
5C=0008 and 5A=3100, then writes 50=5850 from R5, 55=2000,
54=0400 and 57=0018. No DMA or L2 service during selection.
Pointer 13ADE and zero residual persist. Line 20 retains DTR and
DSR, line 23 has neither. Totals are 707 post-load bus bytes and
nine tags. See build/react23/test and negative for all four runs
and rejection of changed opcode, flags, count, truncation and
missing console events on copies.

Full before and after suites and lint passed in build/react23/pre
and post. Post adds replay-act31. No RTL change or route.

An isolated offline probe of the next 09 from rtl-pc0j1p7q is in
build/react23/write.py and check09. The first run (offline09)
incorrectly expected zero control. RTL retained 2000, with OUT 57
equal to 001A. Checking that observed state, all 18 bytes at 13CF6,
pointer 13D08, residual 003C, INCWAR 5854 and 0C passed at 1364664,
3826916, 1365006 and 3827651 in table order. This exploratory
check has no live write confirmation or per-cycle DMA assertions.

## L16A23 ACT Write from LOAD, 2026-12-24

`make replay-act09` checks the console and both streams of rtl-pc0j1p7q
through ACT 31 release, then extracts [84405,84431). The frame matched
build/react23/write.bus byte for byte. Copies with changed opcode,
flags or count, truncated payload, or missing console events failed
(build/act09/negative). CPU comparison ends at LOAD release. The
connected run keeps scanner_run high and checks L2 owners 0840 and
0846 with immediate DSR or five low IN 44 samples per line.

| DSR | Memory stalls | ACT 09 accepted | 0C | Released |
|---|---|---:|---:|---:|
| Immediate | No | 1363803 | 1364663 | 1364664 |
| Immediate | Yes | 3824669 | 3826915 | 3826916 |
| Late | No | 1364145 | 1365005 | 1365006 |
| Late | Yes | 3825467 | 3827650 | 3827651 |

Each run checks both CW reads at 5850 and 5852 (9139/3CF6), then
18 acknowledged writes with alternating high and low lanes, pointer,
residual and payload. Storage 13CF6–13D07 matches at IRQ service and
release. L3 reads 7F=0000 and 77=0008, writes 57=0008, reads
55=2161, 5C=0220, 50=5854 and 52=003C, then writes 7D=8A40,
7E=0050, 7F=0050, 54=0400 and 57=001A. The status has no payload
or tag. Pointer is 13D08, INCWAR 5854, residual 003C and control
2000. Totals are 708 post-load bus bytes and nine tags. No L2
service occurs during this Write. See build/act09/test.

The full suites and lint passed in build/act09/pre and post. Post
adds replay-act09. The live checker rejected altered status and
missing releases, commands and console events on copies of the fresh
guest logs (build/act09/live-negative). No RTL change or route.

## L16A23 ACT 03 from LOAD, 2026-12-24

`make replay-act03` validates rtl-as8o0t6w through ACT Write
release and extracts only [84431,84439). The 03 has flags 00/40
and count 0001. Altered opcode, flags, count, truncation and missing
console events were rejected on copies (build/act03/negative).
Each run starts at LOAD with CPU comparison ending at load release.
The connected path keeps scanner_run high throughout.

| DSR | Memory stalls | Accepted | 0C | Released | Attention 80 | Released |
|---|---|---:|---:|---:|---:|---:|
| Immediate | No | 1364664 | 1364665 | 1364666 | 1371406 | 1371407 |
| Immediate | Yes | 3826916 | 3826922 | 3826923 | 3843183 | 3843184 |
| Late | No | 1365006 | 1365007 | 1365008 | 1371880 | 1371881 |
| Late | Yes | 3827651 | 3827657 | 3827658 | 3844254 | 3844255 |

03 returns automatic status without DMA or a fresh channel IRQ.
Line 20 holds DTR and DSR high. Both leads on 23 are low at 03
release. L3 selects 0846 at 02CC4, 02EF8, 037BE, 037F0 and 041CC.
Each L2 IN 40 returns 0846 with DTR high. IN 44 returns 4020 then
4A20. Immediate DSR gives two pairs. Late DSR stays low for five
pairs, including three more 4A20 reads, then rises.

With both leads high, L3 writes 57=0088, 7E=5B20, 7F=5B20
and 77=0040. It reads 7F=0000 and 77=0008, writes 57=0008,
reads 55=2801 and writes 55=0200 then 57=0018. Control goes
from 2000 to 2200 during Attention and returns to 2000 after
release. Both releases preserve INCWAR 5854, pointer 13D08 and
residual 003C. Totals are 709 post-load bus bytes and ten tags.
See build/act03/test.

Both full regression suites and Verilator lint passed in
build/act03/pre and post. Post adds replay-act03. Altered bus
status, tag, command, releases and operator events failed validation
on guest log copies (build/act03/live-negative). No RTL changed
in this step, so no additional route was run.

## L16A23 ACT 32 from LOAD, 2026-12-24

Run `make replay-act32`. The extractor checks the preceding
conversation in rtl-grssypdw and takes only [84439,84447).
CPU comparison ends at LOAD release. The scanner runs throughout.
The existing owner checks cover line 20 and the re-enabled 0846
owner on line 23, including four or ten L2 input operations before
Attention release. The selection check requires both pairs of
leads high, no DMA, ordered L3 interrupt service and one untagged
0C. Release leaves control 3000, INCWAR 5854, pointer 13D08,
residual 003C, 710 post-load bus bytes and ten tags.

| DSR | Stalls | Accept | Status | Release |
|---|---|---:|---:|---:|
| Immediate | No | 1371426 | 1372078 | 1372079 |
| Immediate | Yes | 3843209 | 3844940 | 3844941 |
| Delayed | No | 1371900 | 1372552 | 1372553 |
| Delayed | Yes | 3844274 | 3845969 | 3845970 |

Both full suites and lint passed in build/act32/pre and post.
Post adds replay-act32. No RTL changed or route was needed.

## L16A23 ACT Read from LOAD, 2026-12-24

Run `make replay-act02`. After validating rtl-29zu8n57 through
ACT 32 release, the extractor takes only [84447,84455), 02 with
flags 60/40 and count 0FB0. The three unused address bytes vary.
The connected path trims the old input at 84339. Neither the stock
chained Read nor the scanner outage supplies this command. CPU
comparison stops at LOAD release. Scanner owner checks cover 0840
and 0846, including the fresh 0846 service before ACT Attention.
Both lines hold DTR and simulated DSR high during the Read.

The bench checks 48 acknowledged DMA reads including four CW
halfwords, each payload pointer, byte lane and residual, then all
44 reply bytes against the Read 12 report with indices 25–26
set to 3C F6 and index 35 set to 09. The interrupt follows the
payload. L3 reads 7F=0000 and 77=0008, writes 57=0008, reads
55=2101, 5C=2080 and 51=4C50, then writes 54=0500 and 57=0018.
Untagged 0D ends the transfer at 755 post-load reply bytes and
ten tags. Release leaves no IRQ, residual or queued response.

| DSR | Stalls | Accept | Status | Release |
|---|---|---:|---:|---:|
| Immediate | No | 1372079 | 1372310 | 1372311 |
| Immediate | Yes | 3844941 | 3845612 | 3845613 |
| Delayed | No | 1372553 | 1372784 | 1372785 |
| Delayed | Yes | 3845970 | 3846648 | 3846649 |

See build/act02/test for the four runs.

Both full regression suites and Verilator lint passed. See
build/act02/pre and post. Post includes replay-act02. No RTL
changed, so the existing integrated block RAM ROS route applies.

## Interface 020 and station replay, 2026-12-25

The unmodified LOAD and connected retries remain the common prefix.
Run `make check` (now also needs iverilog and vvp) for public vectors.
The new tests exercise stalled LH and OUT CRC operands, reset, serial
flags, a data 7E, stuffing across octets, missing clock enable, abort,
pending event hold, overrun and reset/restart. Run these private tests
with the same prerequisites as replay-connected.

| Target | Verified boundary |
|---|---|
| replay-idle20 | 5,100,000 idle clocks after 84339, two timer acknowledgements at 09A12 |
| replay-pu20 | 84397, autonomous SNRM and 19 RR exchanges to Attention |
| replay-link20 | 84413, 47-byte contact Read, 0D |
| replay-actpu | 84475, 61-byte ACTPU Read, 0D |
| replay-lus | 84531 and 84587, two 65-byte ACTLU Reads, 0D |

The PU request branches directly at 84339. Its sequence is 8 after
the two line retries, versus 6 when R5 peers start before N16A.
The contact report uses buffer 1408E and sequence 3. The next three
reports use 140EA, 14146 and 141A2. These are bounded test expectations,
never deposits or overrides. Fast and delayed release clocks for the
two LU Reads are 21355007/23804426 and 28855011/31304499.
All CPU trace comparison stops at LOAD release. After that, assertions
check the running hardware and its I/O. No scanner outage is injected.

The PU test compresses quiescent waits up to the first PCF 8 request.
Then the timer runs every 2,500,000 controller clocks, independent of
host input. A synchronous enable every 2604 clocks models approximately
9600 bit/s. ACTPU and LU tests use 5208 clocks, approximately 4800
bit/s. These are controlled clock choices. Replaying ACTPU at 9600
in build/pu20/actpu/test2 continued RR 11 to timeout without the
I frame. At 4800 the I frame and response pass. The timing dependency
remains open. The C++ peer independently decodes flags, checks stuffing
and residue and encodes replies. It restricts exchanges to the observed
set. The external mode uses actual 3274 responses and checks them
against that set before generating serial bits. No peer logic is in RTL.

Run `make peer20` for the real 3274 without MVS, then use live targets
only after successful replay. The live bridge waits for a verified
channel frame at scheduled command boundaries. Serial service continues
through Attention without host input. The CPU still pauses during
blocking peer exchanges and scheduled channel reads. This is bounded
simulated time, without wall-clock line-rate guarantees.

### Keyboard and BSC continuation

Run `make replay-display replay-enter replay-bsc23`. Display stops at
84531, after the powered ACTLU. For the other two cases stations.py
validates SHA-256 and TCP order in the private enter and detail pcaps,
selects the relevant channel records and adjusts the expected buffer
addresses for the connected branch. Without these captures only the
public tests are portable. The integrated BSC boundary is the write
of 00C8 at 0399A, with 1,069 response bytes and 13 tags. Keyboard
uses Attention, 52/02, 31/09/03, 51/09/03, Attention and 32/02.
The final response ends at 84671 with 986 response bytes and 14 tags.
Its 41-byte Read ends at INCWAR 5860, status 0D, zero residual and
control 2000. Both branches retain LOAD reset and delayed-memory runs.
The line adapter validates the three-frame keyboard response against
the original R5 bytes after checking each actual serial FCS.

### Two-line prototype outside the FPGA source set

Preserve build/pu20/btx, brx and both. In btx the two serial records
were decoded LSB first on valid strobes before the active edge. The
first diagnostic in bsc sampled after the edge and lost the first bit.
The btx/peer/probe.py loopback test removed the leading AA, passed the
two records to i3271 and received 323237FF. In brx and both the first
five Level 2 OUT 44 services after turnaround were 025B6 (4A32),
02654 (4A32 and 4A37) and 0268C (4AFF twice), then 023E6 OUT 45
25C5. These match the detail/events sequence at 23:23:08.755 through
.761 UTC. The final FF is a simulation assumption. The strict offline
build in both/test checks initial EOT, GPOLL and another GPOLL at
29075767/29450713/84228484 and 31543671/31918937/86680771.
The delay from first to second poll is about 2.19 seconds at 25 MHz.

Rebuild in a new directory without replacing any evidence. The scratch
driver requires the project root and the original private vectors.
Use the preserved live.py only for this prototype. Its binary path
is fixed, so the following substitutes the fresh path.

```sh
set -eu
make replay-bsc23
trial=$(mktemp -d build/pu20/dual-XXXXXXXX)
cp build/pu20/both/{*.h,ipl.v,replay.cpp,serial20.py} "$trial/"
for f in run live.py; do
    sed "s@build/pu20/both@$trial@g" "build/pu20/both/$f" >"$trial/$f"
done
bash "$trial/run"
python3 -B "$trial/live.py" bsc23
```

Use `python3 -B scripts/host/check_dual.py build/pu20/both/test`
to recheck both traces. This checks serial records, ordered receive
services, concurrent polling and timer acknowledgement. Altering the
poll byte, EOT byte, timer events or RR control in memory failed this
audit as intended. The checker also accepts a prototype guest directory
and then verifies both transport logs and the Hercules sequence.
The original integrated sources are identified by
`shasum -c build/pu20/both/sources.sha256`. Review the experimental
deltas with `less build/pu20/both/experiment.patch`. Those deltas
assume the private scratch executable location and omit independent
BSC modem timing. Keep them out of the measured FPGA snapshot.

## TSO prompt replay, 2026-12-25

Run `make replay-tso20` with the two private R5 captures described in
[Hercules](hercules.md#sdlc-tso-reference-2026-12-25). stations.py checks
both SHA-256 digests. The first run supplies the SDT-before-SSCP order.
The second supplies the Query Reply and userid prompt. This composite
path uses the connected prefix and the powered ACTLU at 84531.
The stock chained Read at 84339 is excluded. No CPU comparison past
LOAD, hardware changes, NCP deposits or changes to BSC.

The connected buffer allocation first differs by four 92-byte units.
The 4800 bit/s replay includes 336 idle bit periods before NOTIFY.
This lets UNBIND release first. The next chained Reads carry NOTIFY
and the second BIND response together. The alternating Read selections continue
with 52 for the 205-byte Query Reply and 32 for the final Read.
The extractor fixes the measured report addresses, leaving the PIUs
intact. Independent terminal checks compare the client input and
decoded fields and reject truncation, a malformed IAC and invalid SBA.

| Read end | Payload bytes | Event |
| --- | ---: | --- |
| 84547 | 42 | CLEAR |
| 84600 | 80 | SYSREQ |
| 84722 | 42 | TSO BIND response |
| 84776 | 42 | SDT |
| 84830 | 42 | session CLEAR |
| 84885 | 42 | UNBIND |
| 84974, 84982 | 60, 42 | NOTIFY and TSO0001 BIND |
| 85103, 85111 | 42, 41 | SDT and SSCP screen |
| 85175 | 41 | application erase/write |
| 85234 | 41 | WSF acknowledgement |
| 85250 | 205 | Query Reply |
| 85345 | 41 | userid prompt acknowledgement |

In the earlier zero-delay build/tso20-8Vp6xj6x/verified2, fast and delayed release at
96355041 and 98804442 with 1756 response bytes, 24 Attention tags,
INCWAR 5860 and control 2000. Inspect the SDLC tx, L2 IN/OUT 40,
44, 45, 7C and status lines there. The separate check-yccXT4qR
controller run matched all 25 turns and the 136 terminal bytes.

The selected timing in build/tso20-8Vp6xj6x/verified3 released at
93855041 and 96304448 with the same final counters. R5 trace_S.log
places I 1E and I 10 about 303 ms apart in the first reference and
203 ms apart in the second. These intervals include software and
polling delays. The simulated 70 ms turnaround isolates channel
ordering while preserving serial bit rate. In the second reference
look for SVCL2 interrupts adjacent to I 54 at 09:46:16.060952,
I 76 at 09:46:19.245624, I BC at 09:46:23.113206 and I EA at
09:46:23.747938. The copied R5 profile leaves trace_A.log and
trace.log empty. Use the pcap and console for channel evidence.

Full historical suite and lint passed before and after the changes
(build/tso20-8Vp6xj6x/pre and post). Both preserved dual-line checks
passed before and after. The independent ENTER replay still releases
at 84671. The final TSO recipe was also checked with
`make -o replay-display replay-tso20` while the historical suite ran
the display prerequisite separately. See build/tso20-8Vp6xj6x/target.

## 023 terminal, 2026-12-25

Use the reference protocol in [hercules.md](hercules.md#bsc-terminal-reference-2026-12-25).
The targets require the private captures and the same pinned host environment.
Run the public scanner and adapter tests without a guest.

```bash
make check-bsc check-ca2
python3 -B scripts/host/check_dual.py build/pu20/both/test
python3 -B scripts/host/check_dual.py build/host/rtl-ieldeq1a
make replay-bsc23 replay-bsc-poll replay-bsc-terminal replay-bsc-tso
python3 -B scripts/host/check_bsc23.py build/host/rtl-3t7jcnav
```

For fresh disposable guests run one target at a time, with all other
Hercules guests stopped. Each target includes its own replay first.

```bash
make live-bsc-poll
make live-bsc-terminal
make live-bsc-tso
```

The phase at 0399A/84748 remains a separate stop. Fast and delayed
poll tests use two general polls with one complete return, at least
one interleaved timer service and continued 020 activity. Enter and
TSO branch at the first poll, so the R5 lead-in idle polls are omitted.
Both memory timings begin at uninterrupted LOAD and stop the CPU
reference comparison at LOAD release. No outage is inserted.

The pinned TSO capture is bsc23-ahZCshZ9. Its connected suffix is
962 bus bytes (R5 84616 through 85578 exclusive) and 860 reply bytes
(R5 1137 through 1997 exclusive). The two paths have different earlier
activation lengths. The extractor verifies the capture hash and TCP
continuity, and checks the six 3270 output records against CRC-checked
BSC text. It maps only the ten measured NCP report addresses listed in
tso23.py. No NCP data or instruction is patched. The bridge consumes
the actual i3271 response at every turn. Normalized turns omit repeated
idle general polls. The testbench still checks every transmitted bit
through byte assembly, and supplies a peer EOT for each idle poll.
The first select ACK has 4,400,000 clocks (176 ms) of extra latency
to let the two pending reports release before screen completion. This
is a simulation timing choice. Other response schedules can group
different PIUs in one Read. Never answer a changed chain by assuming
the endpoint alone is equivalent.

| Connected end | Event |
| ---: | --- |
| 84748 | T16A23A1 activation and initial transmit request |
| 84862 | Independent empty Enter and error screen release |
| 84947 | LOGON branch, three chained report Reads released |
| 85082 | Short 01 and subsequent 09, single report release |
| 85360 | IKT00405I acknowledged |
| 85376 | PA1 reported |
| 85591 | LOGON command line and unlock acknowledged |
| 85607 | Second LOGON reported |
| 85710 | IKJ56700A acknowledged |

The strict run build/bsc23-AxblDHBS/strict/try2 reached 85710 at
113862142 and 116321717 clocks, 1929 response bytes, 24 Attention
tags, INCWAR 5878 and zero control and residual. It checks 40 serial
transmissions per timing. The earlier scratch runs under that build
directory were diagnostic and are not release evidence.

The pre-change suite and lint are in build/bsc23-AxblDHBS/pre.
The final suite and lint passed in integrated.log in that directory.
The saved integrated-suite runs a copy of the Makefile with the
Verilator IPL build redirected to a separate directory. For a fresh
run use the [full regression suite](#full-regression-suite). The live launcher
in strict/live.py differs from scripts/host/live.py only in the
executable path. Its replay.cpp and assignment.h match the final
sources. See strict/live1 and the [guest](hercules.md#live-023-userid-prompt).
Both historical check_dual.py audits still pass.

The IKJ56700A reference screen has SHA-256
`1385902f942e84436be17b48bf9d229b5c172cbcadd34f2313474d5ce04eaded`
over the full 213-byte transcript. The pinned extractor checks all
keyboard records, CRCs, output translations and final fields before
replay. A different R5 run, bsc23-tcND85TB, grouped three Reads
after 32 at 84934 where the successful reference has one. Preserve
these separate traffic patterns. The bounded bridge accepts only the
verified sequence. A different timing or grouping needs another
capture and offline replay.

## Session 1 scanner regressions, 2026-12-27

Run `make check`. The independent targets are check-elaboration
(Icarus and Verilator, full controller), check-scanner (port transactions
and wire comparisons), check-bsc (seed 3705 and peer checks) and
check-sdlc. Tests use ABAR selection, writes, L2 entry, snapshots and
first IN 40. They do not seed private ICWs. The bsc_tb top selects the
framing suite in scanner_tb. Test all 32 combinations of LCD C/D,
PCF 4/5 and eight offsets. Serial spacing includes four-clock stress
and 2604/5208 clocks at 25 MHz. See [IBM behavior](type2-bsc.md).

For full offline compatibility, use the [full regression suite](#full-regression-suite). The following subset follows both terminal branches
from LOAD with both memory timings.

```sh
make replay-line23 replay-act02 replay-idle20 replay-enter replay-bsc-tso replay-tso20
```

These depend on private generated inputs and original captures. Keep
the outage separate from the connected runs. Do not enter credentials.
The historical traces above remain measurements of their own RTL.
Run `python3 -B scripts/host/check_dual.py --ibm build/poll-XXXXXXXX`
on fresh poll logs. Omit --ibm for the legacy prototype and earlier
integrated captures. The new checker requires one 003 leading mark per
transmission and just one SYN service in the EOT response.

The replay peer drops DCD with DTR and delays DSR by 1024 clocks in
the late cases. Previously DSR depended on a count of premature L2
requests. The timer phase is offset by 75000 clocks after transmitter
startup. The interval stays 100 ms. BSC peer replies allow a bit
interval for CTS release, retaining the longer measured-script delay
where applicable. These are simulation schedules. All line and host
byte comparisons remain enabled. The historical trailing FF beyond
the peer response is a wire mark interval supplied by the testbench.

## BSC response variants, 2026-12-27

Run `make check replay-bsc-variants` with the preserved private
captures. The target includes replay-bsc-tso and its dependencies.
All variants start at LOAD, retain the truncated-transfer reset pass,
end CPU comparison at LOAD release, keep scanner_run asserted and
use connected 84339. Each new name rejects a live argument before
any channel exchange. The outage through 84450 remains independent.

| Vipl mode | Stimulus | Fast clock | Delayed clock | Last check |
|---|---|---:|---:|---|
| bsc-terminal | original Enter | 46437009 | 48896744 | 84862 |
| bsc-retry | delayed CTS, bad BCC and output NAK | 46437009 | 48896604 | 84862 |
| bsc-tso | 176 ms selection ACK0 | 113937052 | 116396715 | 85710 |
| bsc-ack180 | 180 ms selection ACK0 | 113937052 | 116396715 | 85710 |
| bsc-ack200 | 200 ms selection ACK0 | 71436828 | 73896518 | 85376, mismatch before acceptance |

Positive clocks are the final 0D status log entries. ACK delays are
minimum waits at 25 MHz from the first phase 111 selection. The first
RX bit still waits for the next 5208-clock strobe. The 180 ms case
converges on the same release despite the later ACK. In the fast run
the eighth transmission ends at 49913514 instead of 49809362, but
the eleventh ends at 54314312 in both. At 200 ms transmission 11
is a selection ending at 56814095. At 180 ms transmission 11 is a
general poll. The delayed equivalents are 56772489 and 59267087.
The [dispatch trace below](#line-023-completion-and-phase-117-dispatch)
follows the 100 ms timer service before these transmissions. At 200 ms the
first different response byte is index 1628 in phase 125, Read 02.
The low byte of the mapped report pointer at suffix offset 558 gives
498A instead of 49E6, one 92-byte slot earlier. The negative test
requires this exact difference and exits before the handshake.
No alternate chain or new mapping is inferred. These three samples
do not establish a timing threshold.

The retry peer delays the initial CTS by three bit periods, flips
bit zero in the first check byte of the captured keyboard block and
waits for the serialized NAK before returning the intact block.
NCP sends ACK1 and the input report. The initial strict run stopped
at response 1095, bus 84764. The retry comparison alone expects
425A in place of 41FE at offsets 26–27 of key23.reply, consistent
with an extra 92-byte slot. There is one idle poll before selection
instead of two. The peer then sends NAK once for the displayed text
and requires the identical full transmission before ACK1. Eleven
transmissions lead to 1177 reply bytes, 15 tags and INCWAR 586C.
The [buffer trace below](#bsc-report-buffer-trace-2026-12-27) resolves
the allocation behind the input address change in offline replay.

See [IBM modem and transparent monitor coverage](type2-bsc.md#modem-and-transparent-traffic-checks-2026-12-27)
and [R5 differences](hercules.md#saved-023-audit-and-offline-peer-limits-2026-12-27).
Private evidence is under build/bsc-study-vcQxbplh. The original
suite and lint use separate pre and post trees with suite.log in
each. The three final additional Vipl commands used the same sources
and private baseline vectors in try5, with logs retry, ack180 and
result respectively. Earlier trial directories are exploratory.
slow200 ran delayed alone, changing the stall sequence relative to
the standard harness. Use try5/result for the table.

Both full suites and lint passed. The pre/post stop records matched
for connected Read 12, outage, 0399A/84748, Enter 84671, BSC 84862
and 85710, and SDLC 85345. Independent decoding in audit.py counted
11, 40 and 18 complete transmissions respectively per timing in the
three variant logs. The 200 ms stop can interrupt a later transmission.
The rejection checks are in try5/reject-bsc-*.

### BSC report-buffer trace, 2026-12-27

The saved try5/ack180, result and retry logs identify the first
differing Read bytes. A scratch copy of the replay harness logged
acknowledged memory transactions from phase 70, when line 023 peer
traffic begins. The focused logs, instrumentation and store comparison
are in build/bsc-buffer-pool-5tm0bf02. The full
`make replay-bsc-variants` target passed in build/bsc-buffer-trace-ggk1qbyh
with output in variants.log. Both memory timings ran from LOAD with
the normal truncated-transfer reset pass. Removing the probe lines
from the retry, 180 ms and 200 ms logs reproduces the three saved
logs byte for byte.

The saved NCP listing in build/host/ncp/prt/prt00e.txt identifies
SYSBPCBC at 00754, the free-list head at 007C4, the free-list tail at
007F0, and the channel input queue CXCAIQ at 04BA0. The table gives full
buffer addresses. The trace logs their low words at 007C6, 007F2 and
04BA2. Clock pairs are fast / delayed.

| Comparison | First differing free-pool operation in trace order | Fast clock | Delayed clock |
|---|---|---:|---:|
| 180 ms, phase 117 | L4 at 086EC increments the free count by one (01DD to 01DE). L4 at 086FA returns 14920 at the tail. | 53930448 | 56380400 |
| 200 ms, phase 117 | L3 at 086EC increments the count by two (01DD to 01DF) during Read setup (command 32, cursor 85214). L3 at 086FA updates the tail to 14474. | 53929434 | 56377865 |
| Original Enter, phase 82 | L4 at 08592 advances the free head from 1424C to 142A8 for a work buffer. | 30087586 | 32565341 |
| Bad-BCC retry, phase 82 | L3 at 086EC restores the free count (01E1 to 01E2). L3 at 086FA returns the rejected receive buffer 141F0 to the tail. | 30092391 | 32566933 |

The release code marks the buffer header at 0867C before updating the
count. At 180 ms the first such store in this divergence is to 14922
at 53930416 / 56380327. At 200 ms it is to 1480E at
53929361 / 56377681. After the 180 ms return of 14920 and before Read
setup, L4 at 08592 leases work buffer 1497C at 53932539 / 56385440.
At 200 ms Read setup runs first and the 14920 return occurs later
at 56430353 / 58880064. The phase 124 report then takes the current
free head at the same L4 instruction 08592. The 180 ms head is 149D8
at 68932467 / 71385339. The 200 ms head is 1497C at
66432467 / 68885273.

Both Enter paths first take 141F0 through L2 at 024C8. The original
path holds it for the report and starts clearing work-buffer header
1424E at L4 08588 at 30087574 / 32565311. With bad BCC, L3 marks
141F2 at 0867C at 30092359 / 32566861 before returning 141F0 to
the tail. L2 at 024C8 takes 1424C for the intact replacement
at 30477318 / 32951222. The later output NAK follows the differing Read.

| Replay | Report buffer | L4 enqueue at 074FC | L3 dequeue at 074EA | L3 writes CW pointer at 07408 | L3 returns report to pool at 086FA |
|---|---|---|---|---|---|
| 180 ms | 149D8 | 69782935 / 72250305 | 73936542 / 76395365 | 49E6 at 73936669 / 76395702 | 83929427 / 86377728 |
| 200 ms | 1497C | 67283095 / 69750583 | 71436542 / 73895713 | 498A at 71436669 / 73896064 | Beyond the stop |
| Original Enter | 141F0 | 30088823 / 32568432 | 33936655 / 36395735 | 41FE at 33936782 / 36396038 | 46436406 / 48895117 |
| Bad-BCC retry | 1424C | 30859619 / 33344677 | 33929633 / 36378323 | 425A at 33929760 / 36378630 | 46436406 / 48894972 |

L3 writes the low word of the data address (buffer base plus 0E)
at 04C4E. CA DMA fetches that word for Read 85376 or 84764. At 200 ms
the comparator returns at 71436828 / 73896518 before the host accepts
byte 1628. The 200 ms release of 149D8 at 67753820 / 70226739 is for
the separate work buffer leased after 1497C. The report remains
outside the free pool through the stop. These traces establish the
allocation and queue order for the tested schedules.

#### Line 023 completion and phase 117 dispatch

The order changes in the L3 communications line timer, `CXCCLINT`.
The general poll in transmission 10 receives EOT on opposite sides
of the same interval tick. L2 at 026C0 records the receive completion
in the line 023 CCB at 0587C. The subsequent L3 store at 048A4 posts
the timer command to CCBTIME at 058AA. The first dispatch decision
that changes the pool order is whether the preceding tick sees that
new command. Clock pairs below are fast / delayed.

| Event | 180 ms | 200 ms |
|---|---:|---:|
| L2 records EOT completion at 026C0 | 51022857 / 53512352 | 51517617 / 54012333 |
| L3 posts the command at 048A4 | 51023071 / 53512849 | 51517831 / 54012842 |
| Shared interval tick separating the two postings | 51428536 / 53875630 | 51428536 / 53875630 |
| L3 requests scanner-completion PCI at 097CE | 53928768 / 56376188 | 56428768 / 58876178 |
| L4 first reads the corresponding call4 cause 0100 at 00186 | 53929615 / 56378310 | 56429500 / 58878014 |
| L5 calls the 14920 release at 11EB8 | 53930273 / 56379945 | 56430158 / 58879587 |
| Host command 32 accepted at cursor 85214 | 53936117 / 56394258 | 53929095 / 56376959 |

On the separating tick, L3 at 095EE reads CCBTIME as D000 at
180 ms and CE00 at 200 ms. The timer loads the new one-tick count
0140 into CTBWORK at 058A6 at 180 ms. At 200 ms it services the
prior command and reloads 3C40. On the next tick at
53928536 / 56375630, the 180 ms run reads D080 and takes the
known-command path. The decrement at 0961C exhausts 0140, and
09638 selects the CMD1 timeout path. The 200 ms run reads 5080
and takes the new-command path, writing 0140 at 0960E. Its
CMD1 dispatch comes on the following tick at 56428536 / 58875630.

On the timeout path, L3 selects scanner owner 0846, reads the
LCD/PCF/SDF at 096C8, updates SCF/PDF at 097C2 and posts PCI3
at 097CE. The follow-on L3 service at 03D4C reaches 041D4 and
requests L4 at 079E6. L4 takes the call4 interrupt and the work
reaches L5 with 14920 in R3. L5 calls L4 at 11EB4 to clear its
link fields at 08AA8 and 08AB2, then calls the release at 11EB8.
L4 marks the header at 0867C and appends the buffer at 086FA.
At 180 ms L5 then calls L4 at 117DA to lease 1497C at 08592
and reaches 117EA with that buffer in R3, all before command 32.
At 200 ms the host's phase 117 Read setup has already run by
the time the timeout path releases 14920 in phase 122. The
phase 124 report reaches the lease path with 1497C still at the
head. The pool and channel results are recorded in the table above.

The retire and storage logs are in `build/bsc-dispatch-MncGI7Nq`.
The extended CCB timer histories are in `build/bsc-timer-W5DEtVoZ`.
Both scratch probes ran from LOAD at both memory timings. With
the added probe lines removed, their outputs match the saved
180 ms and 200 ms logs byte for byte. The 200 ms runs stop at
Read 85376 before accepting response byte 1628.

## Full regression suite

Run from the repository root before and after functional changes. Save each run
in a fresh build tree with the preserved private inputs available for reading.
See [lab preservation notes](handoff-history.md#preserve-the-lab).

```sh
make check replay-smoke replay-ncp host-ncp-check replay-break replay-write replay-write2 replay-write3 replay-load replay-diagnostic replay-initest-next check-validity check-ca2 check-adapters check-initest-handoff check-initest-slice check-initest-plan replay-activate replay-peer replay-line23 replay-connected replay-select23 replay-write23 replay-noop23 replay-select52 replay-read02 replay-act31 replay-act09 replay-act03 replay-act32 replay-act02 replay-idle20 replay-enter replay-bsc-tso replay-bsc-variants replay-tso20 && verilator --lint-only --top-module ipl rtl/*.v
```

This retains the connected 84339 and separate outage checks, 0399A/84748,
Enter, BSC recovery and both TSO prompt paths. After RTL changes run
`ISE_NETWORK_NONE=1 make resources` for the integrated block RAM ROS.
Record the staged inputs and implementation results.
