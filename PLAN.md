# IBM 3705 on the XC6SLX16

See the [ALD comparison, front panel and scanner plan](docs/ald-fidelity-plan.md) for the measured baseline and proposed acceptance tests.

## Current implementation priority

1. **CCU conformance.** Begin with interrupt selection and resumption
   under memory stalls. Continue with the remaining instruction,
   addressing, cycle-steal and machine-check coverage.
2. **Type 2 channel adapter conformance.** Use IBM command, status
   and control-word requirements for directed tests. Check transfer
   counts, chaining, Attention and error recovery under backpressure.
3. **Scanner and line integration.** Keep the saved BSC and SDLC
   exchanges as regressions. Reserve terminal interoperability,
   physical modem timing and hardware error recovery for tests with a
   real terminal and controller. Treat 3271 and 3274 emulator results
   as observations of those implementations.

The [active handoff](NEXT_AGENT.md) defines the first CCU test. The
[session roadmap](docs/rtl-remediation.md#eight-session-roadmap) sets
the current work order. The steps further down define project exit tests.

## Offline BSC recovery and timing, 2026-12-27

[Two-timing replay](docs/verification.md#bsc-response-variants-2026-12-27)
now exercises bidirectional NAK recovery through 84862 and a second
ACK0 schedule through 85710. At 200 ms both runs detect the same
report pointer difference at 85376. The [dispatch trace](docs/verification.md#line-023-completion-and-phase-117-dispatch)
explains the buffer allocation order. Keep the 176 ms live schedule and
the credential boundary. Preserve the [R5 differences](docs/hercules.md#saved-023-audit-and-offline-peer-limits-2026-12-27).

The unselected 3271 transparent monitor and scanner octet checks
are separate. Future transparent data transfer needs an appropriate
other endpoint, independent block checks and a captured host path.
Physical modem timing, sustained error handling, SDLC work and
priority arbitration remain open.

## BSC TSO investigation, 2026-12-25

The 023 branch now serves an actual simulated 3271 and TN3270 client
with 020 still connected. Preserve 0399A/84748 as the historical
boundary. Empty Enter reached MVS and displayed INPUT NOT RECOGNIZED.
The live RTL guest rtl-utb5zha8 and both deterministic memory timings
reached the userid prompt at 85710. All 213 terminal bytes matched R5.
The live capture includes 166 simultaneous RR exchanges and 34 timer
services after the initial BSC EOT. The reference uses LOGON, PA1, LOGON. Stop on IKJ56700A.
No authentication is in scope. See [the reference](docs/hercules.md#bsc-terminal-reference-2026-12-25)
and [regressions](docs/verification.md#023-terminal-2026-12-25).
The SDLC priorities below are historical.

## TSO sign-on, 2026-12-25

The R5 reference and live RTL reached IKJ56700A ENTER USERID - on
T16A20A1. The pre-authentication records match byte for byte.
See [evidence](docs/hercules.md#live-rtl-userid-prompt) and
[replay](docs/verification.md#tso-prompt-replay-2026-12-25).
Keep the bounded SDLC pre-authentication exchange as a separate regression.

## Station communication, 2026-12-25

The unmodified NCP now polls a simulated 3274 on the serial 020 path.
From connected offset 84339 the PU and both LUs reached IST093I.
A separate display run carried Enter to MVS and returned its
UNSUPPORTED FUNCTION screen. BSC cluster and terminal activation
also reached IST093I. The integrated BSC path ends at 0399A.
A separate two-line prototype in build/pu20/both reached serial
GPOLL, EOT reception and another GPOLL alongside SDLC in replay and live rtl-ieldeq1a.
Both 3271 responses matched. Between polls there were 108 RR
exchanges and 22 interval services.

Next integrate the prototype after checking synchronization and
turnaround against IBM documentation. Exercise a powered 3277,
transparent blocks, invalid block checks and recovery. Investigate
ACTPU at 9600 bit/s and the remaining host wait points. Demonstrate
a positive application session. The new FPGA image has XST estimates
only. A valid isolated MAP license is needed for placement and timing.
See [live runs](docs/hercules.md#live-station-branches-2026-12-25),
[verification](docs/verification.md#keyboard-and-bsc-continuation)
and [resources](docs/resource-usage.md#type-2-sdlc-snapshot-2026-12-25).

## Decision to make

Can this board run unmodified 3705 software, service Hercules and four physical lines concurrently, and retain enough resources for the original panel? Start with the CCU executing the local IPL bootstrap under Verilator. Measure the growing RTL in ISE from the first working instructions. Defer electrical panel bring-up until the complete design routes and passes the workload.

Proposed baseline for review is a local 3705-II with 256 KiB, one Type 2 channel adapter (CA2), one Type 2 communications scanner (CS2), four selectable line interfaces and the installed panel. Start with NCP V3 as in R5. Keep 64/128 KiB configurations for regression. Verify the actual model, panel variant, line sets, clock sources, rates, duplex combinations and host software before freezing this profile. Include every instruction, register, check and operator function of the selected configuration, even if the first NCP never uses it. Track other installed options explicitly. Remote diskette load, alternate adapters and scanner generations require separate acceptance cases if fitted or requested.

SNA runs through the host, NCP and terminal over SDLC. Keep line framing, scanner service and interrupts in hardware and let the original software perform its part. Require a real start-stop workload as well as a UART test. Identify a supported terminal, control program and host access method early. Success with an SDLC NCP generation does not establish async support.

## Evidence and source map

The local [maintenance manuals](requirements/) are SY27-0107-6 with later update sheets. References below are one-based PDF pages. All 840 pages were scanned via embedded text, with targeted reading. OCR confuses B/8, II/11 and hexadecimal digits. Check each implemented field, polarity and timing against the page image and applicable update before signing it off.

| Volume | Pages to start with | Use |
|---|---|---|
| 1 (276 pages) | 18–25, 66–75, 80, 100–180, 200–220 | Panel controls, machine cycles and cycle stealing, stopped register/storage operations, test patterns, instruction sequences, external controls and storage checks |
| 2 (288 pages) | 9–20, 38–40, 60 | CA2 states, external registers, Write IPL control word fetches and read transfers |
| 2 | 99–120, 140, 150–160, 180 | CS2, interface control words (ICWs), level 2 timing, 1050/2741 and start-stop sequences, wrap and line clocks |
| 3 (276 pages) | 40, 80, 113–118, 160, 180, 200, 219 | Power checks and variant identification. Section F covers Type 3/3HS scanner paths. Compare BSC and interrupt behavior only where applicable. Sections G/H cover other channel options. |

Use [IBM3705_R5 at 73994e8](https://github.com/snhstq/IBM3705_R5/tree/73994e8d6b1dd3b20903a7cb4da9fbeb70b84ea4) as a runnable comparison. Inspect I3705/i3705_cpu.c, i3705_Eregs.h, i3705_chan_T2.c, i3705_scan_T2.c, i3705_lib.c and i3705_panel.c alongside Hercules files/comm3705.c. The scanner header warns of single-line limitations and omitted oscillator selection bits. Test the current behavior independently. Resolve discrepancies against IBM documentation and diagnostics. Record exceptions and review licensing before reusing code or distributing software images.

## Boundaries

    Hercules + R5 comm3705  <=> TCP bus and tag <=> C++ bridge
                                                        |
                                      direct simulation or Pi parallel bus
                                                        |
    virtual or physical panel <=> CCU + storage arbiter + CA2
                                      |            |
                               external SRAM     CS2 + four line interfaces
                                                        |
                                    bit/clock peers or physical transceivers

Use synthesizable Verilog compatible with both Verilator and ISE. Use C++ for clocks, stimulus, transport, trace comparison and device models. No C++ instruction execution, scanner decisions or direct memory loading in the final IPL test. Implement a shared transaction interface with command, flags, chaining, count, data, end, status, attention, reset and backpressure. Keep channel control words, cycle steals, interrupts and status generation in RTL. Preserve independent attention delivery under data stalls.

## Steps and exit tests

1. **Capture the local IPL reference.** Pin R5 as above. Enable the first Type 2 adapter and follow i3705_cpu.c CPU reset and cpu_boot. Extract and checksum the 512 bytes of maxiROS copied into writable storage at X'00000'–X'001FF'. R5 requests level 1 with GR[0][0] at X'00010', where the first two bytes are 00 82. Capture the actual first fetch, initial external inputs and instruction trace in SIMH. Identify the first reproducible point where progress requires a channel event. Record its address, state and preceding I/O sequence as the stop condition. No Hercules or NCP installation required for this test.
2. **Execute that trace in Verilator.** Use a synthesizable multicycle CCU, a storage request/response interface with byte enables and a C++ memory model with variable latency. Start with a preloaded post-copy image for instruction debugging. Implement fetch, decode, register groups, flags and just the operations encountered, failing loudly on unknown instructions or unexpected external reads. Replay adapter inputs only. Compare every retirement as described in step 5 and save a waveform around the first mismatch. Then make RTL LOAD copy ROS into RAM and enter level 1. Require both starts to agree through the recorded channel wait with a bounded timeout. Test repeat LOAD after corrupting the RAM copy. This milestone ends before channel Write IPL.
3. **Measure the working CCU as it grows.** The [module photo](requirements/IMG_7837.JPG) shows XC6SLX16, FTG256, 2C. Use xc6slx16-2-ftg256 provisionally. Reuse the sibling HP21xx_IO_FPGA Docker/ISE 14.7 runtime and smoke flow. Adapt scripts/fpga.py and scripts/controller.py locally because the part checks and tool arguments assume LX9/TQG144. Run XST through MAP, PAR and timing with a provisional clock and observable outputs from the first working fetch path. Inspect trimming and record incremental costs. Keep bootstrap RAM separate in reports. Repeat after each major block. Defer pin assignments and SRAM selection until measured bandwidth and I/O needs are available.
4. **Establish the host reference after the bootstrap runs.** Pin Linux, Hercules, the matching R5 device module, R5 configuration and hashes of locally available NCP/SSP and host images. Follow R5's 0660 example on port 37051. Demonstrate cold channel load, VTAM activation and repeatable terminal exchanges with I327x 3274 and 3271 peers using the appropriate generations. Capture both sockets, memory checkpoints, interrupt and external register traces, host console and terminal transcript. Establish async test software separately. Keep deterministic synthetic tests available without host images.
5. **Complete the central control unit (CCU).** Use a multicycle datapath and explicit IBM machine-cycle boundaries. Test register groups, addressing and wrapping, arithmetic flags, branches, external I/O, timer, all five interrupt levels, masks, nesting, EXIT, checks, stop and single step. Compare instruction retirement records with R5 using identical initial state and scheduled inputs. Include address, instruction bytes, changed registers, flags, level and memory writes. Test all legal encodings and documented invalid cases. Use manual-derived timing vectors for arbitration and simultaneous requests.
6. **Bring up CA2 through TCP.** Reproduce the R5 bus then tag connections, device identification, eight-byte CCW header, command-specific data/status and acknowledgements from captures. Ignore unused address bytes in comparisons. Implement exact stream reads for fixed fields. Exercise short transfers, fragmented/coalesced writes, sense, busy, attention, chaining, disconnect and reset. R5 uses single recv calls in several paths. For ambiguous variable lengths, document peer limitations and test a paired framing change separately if necessary. Replay first, then boot from reset via actual Write IPL. Compare loaded bytes, start address, interrupt sequence and host-ready state with step 2.
7. **Implement one complete scanner path, then four.** Verify ICW reads/writes at X'40'–X'47', scan limits, address selection, bit service, level 2 requests, diagnostic wrap and overrun. Use independent serial bit generators and decoders. Exercise SDLC flags, stuffing, FCS and abort, BSC synchronization, transparent DLE, block checks and turnaround, and async data length, parity, stop, break and framing errors. Allocate functions between line hardware, scanner and software per IBM. Compare wire bits and software-visible events. Repeat each mode on every port.
8. **Run worst-case integration.** Run four SDLC, four BSC, four async and mixed 2+1+1 permutations at agreed maxima with independent phases, bidirectional traffic where supported, channel bursts and panel reads. Measure worst service latency, FIFO peaks and CPU progress. Inject clock loss, corrupt frames and reset one line. Require no unintended loss, duplicate data, cross-line state or starvation and documented recovery. Run repeated IPL, logon, traffic and logoff. Save a long seeded soak and its replay result. Re-route the complete design.
9. **Validate the Pi transport in simulation.** Reconcile the evolving KiCad netlist, module pins, bank voltages, SRAM timing, line clocks and panel wiring before board sign-off. Test the chosen memory controller for address aliasing, byte lanes, turnaround and contention. Start with an 8-bit bidirectional data path, direction, request/acknowledge, reset and attention subject to netlist review. Define ownership, idle state, turnaround, lengths, timeout and resynchronization. Latch data across the handshake, synchronize control and use asynchronous FIFOs where clocks differ. Drive actual RTL pins from a C++ Pi model with randomized Linux stalls. Replay step 6 through both paths and require identical ordered transactions and statuses. Size queues from measured stalls and peak rates. On hardware run the same TCP bridge locally on the Pi with a GPIO backend, then measure throughput and timing with a logic analyzer.
10. **Verify the panel virtually, then physically.** Script every switch position and lamp source including power/reset, channel selection, load, stop/start, stepping, compare, register/storage operations and test modes. Check interlocks, bounce, held keys, multiplex timing and lamp persistence using IBM procedures. Include this RTL in final fit. After fit approval bring up clocks and SRAM self-test, Pi loopback, one then four ports and finally the panel. Verify driver levels, loads, current limits and safe reset on dummy loads before attaching the panel. Repeat the scripted operator sequence and terminal workload on hardware.

## FPGA decision rules

[Xilinx DS160, table 1](https://dlnmh9ip6v2uc.cloudfront.net/datasheets/Dev/FPGA/ds160.pdf#page=2) gives 2,278 slices, 18,224 flip-flops and 32 × 18 Kibit BRAMs. Even using parity bits that is only 72 KiB raw. Reserve BRAM for control store, ICWs, register files and queues. The [FPGA sheet](kicad/IBM3705VHDL/FPGA.kicad_sch) and PCB include CY62146. The [CY62146E family](https://www.infineon.com/assets/row/public/documents/10/49/infineon-cy62146e-mobl-4-mbit-256k-x-16-static-ram-datasheet-en.pdf) provides 256K × 16, or 512 KiB nominal. Verify the fitted suffix, actual wiring and timing. Budget extra accesses for check bits if stored separately.

For each build publish ISE XST, MAP, PAR and timing reports for the exact part, constraints and revision. Track slices, LUTs, registers, BRAM, clock resources, pins by bank, worst slack, unconstrained paths, SRAM bandwidth and maximum cycles between services. Derive clock needs from IBM timing and the worst concurrent workload. Include external setup/hold, clock crossings and bus turnaround. Verilator proves functional behavior under modeled conditions. Only implementation reports and board measurements establish physical feasibility.

- Proposed early warning at 80% of slices or BRAM. Investigate packing and routing, share ALU and scanner work, and remeasure latency. Keep independent bit capture on all ports.
- Proceed when the full design routes with all required timing met, justified exceptions, legal pins and passing workload tests. Record remaining margin.
- If the target misses, identify whether the limit is logic, memory bandwidth, I/O, timing or the board. Try one measured optimization pass. If still blocked, compare larger devices on the same design, tool support, voltage compatibility, PCB impact and timing reports before committing. Preserve the four-line and panel requirements.

## Live terminal experiment

The [one-line LX9 bench](benches/informer213/README.md) reached
**IST093I N16A ACTIVE** on 2027-01-02 with Pi 3 Hercules over SMI.
Both physical line interfaces remain unconnected in the IPL image.
Follow the [SDLC terminal plan](benches/informer213/terminal.md) for
direct FPGA clocking and modem control through the SyncDongle with
the Blue Pill removed. First target the Informer 213 on line 020,
then a remote IBM 3174 with a 3178 on coax.

### Optional USB reference with the Blue Pill fitted

Use [SyncDongle](https://github.com/MattisLind/alfaskop_emu/tree/d62bfa4e1d28feac3b6a3793c6ceb69d2f6498ce/hardware/SyncDongle) with [SDLCBridge](https://github.com/MattisLind/alfaskop_emu/tree/master/Utils/SDLCBridge) first. Its Informer 213 example used a modified emulator. Compare USB records, clock ownership, bit order and FCS handling with R5 before connecting. [BSCBridge](https://github.com/MattisLind/alfaskop_emu/tree/master/Utils/BSCGateway/BSCBridge) documents missing transparent mode. Capture and replay USB traffic before live pacing. When firmware terminates framing, reconstruct the line at the simulated peer and report which physical functions were bypassed. Use a separate async serial adapter as needed. Measure wall-clock simulation throughput and USB jitter before interpreting live timeouts. Retain independent bit-level tests for every mode.

## First implementation review

Bring the reproducible SIMH maxiROS trace, matching Verilator run through the first channel wait and preliminary LX16 utilization and timing reports. List all stubbed inputs and unimplemented instructions. Use measured memory traffic to guide the next board revision. Full fit remains open until the integrated build.

## Type 2 milestone reached (2026-12-23)

[Verification and live run](docs/verification.md#type-2-write-ipl-2026-12-23)
cover the first part of step 6. The Verilog CCU and adapter executed
maxiROS and N16A through Write IPL status 0C in deterministic replay
and against isolated live Hercules. The original host installation is
the R5 reference. At this milestone only R5 had reached IST093I.

Step 6 now also covers [Write Break](docs/verification.md#n16a-write-break).
In one boot, replay and disposable Hercules reached 09 status 0C,
completed the following 03 and observed the first 01 header (0200).

[First ordinary Write](docs/verification.md#first-ordinary-write)
now passes replay and isolated live Hercules in the same boot as
05 and 09. The first 01 filled 00000–001FF, returned 0C and
completed the following 03.

[Second ordinary Write](docs/verification.md#second-ordinary-write)
also passes replay and isolated live Hercules. The second 01 filled
00200–003FF, returned 0C and completed the next 03. The third 01
header and both CWs are verified.

[Third ordinary Write](docs/verification.md#third-ordinary-write)
passes replay and isolated live Hercules. One 01 transferred 0028
bytes at 1FFD8 and 01D8 at 00428, returned 0C and completed the
following 03. The fourth header and CW 8800 0600 are verified.

[Full N16A load](docs/verification.md#full-n16a-load) passes deterministic
replay and isolated live Hercules. The CCU executes the restored image
at 13728, transfers from level 1 to level 3 and returns 8C on the last
Write. Hercules reports IST270I.
The generated PCCU operand INITEST=NO disables the optional test.
[CXFPRIOR](docs/verification.md#n16a-startup-validation) independently
checks CSB1 enable. Replay and live reach the successful return.
The missing-block run sets CSB1BAD and a fresh LOAD recovers.
`make replay-diagnostic` and `make live-diagnostic` retain the load
boundary. [Integrated ISE measurements](docs/resource-usage.md)
include CA2, both validity latches, OUTCWAR and arbitration.

[Extended YES](docs/verification.md#extended-yes-from-load) passes D,
E, all five levels and the 256 KiB storage path. Two isolated guests
delivered the first control-program payload after the test. The NO
continuation reaches the fourth Read, with the first mismatch in the
outbound chain. At this milestone only software R5 had reached IST093I.

Prioritize [pre-NCP adapter diagnostics](docs/diagnostics.md#adapter-diagnostics-before-ncp).
Keep `make check-adapters` independent of host captures. Seek compatible
IFT media and configuration data, then exercise CA diagnostic wrap
and scanner registers and interrupts under DCM. Keep the two paths
separate from activation and retain the original stops. See
[the original diagnostic brief](docs/handoff-history.md#original-implementation-brief).

## Synthetic adapter checks, 2026-12-24

Synthetic selected CA reset, initial selection through Command Out,
scanner check/L1 and the first ICW pair now pass from LOAD. See
[the 54-read tests](docs/diagnostics.md#x403-initial-selection-and-x603-results-2026-12-24).
The Attention fix removes a spurious interrupt and its error record.
Replay and isolated NO reach 51 after the fourth Read (83969).
The [sixth Read](docs/verification.md#fourth-read-fix-and-sixth-read-boundary-2026-12-24)
is the next divergence. Investigate interface 023, ICW staging and
the missing second output buffer. See the resolution below.

## N16A active from LOAD, 2026-12-24

The [sixth Read investigation](docs/verification.md#sixth-read-turnaround-and-tenth-read-release-2026-12-24)
resolved the missing link by allowing dispatch during host turnaround.
Ten Reads pass in both replay modes. Disposable NO reached IST270I,
IST631I for L16A23 and L16A20, then IST093I N16A ACTIVE. Controller
activation is proven with both links down. Next compare the later
line 20 retry at Read 11 with i3274 attached in R5. Verify modem
inputs and PCF 2 before SDLC traffic or terminal claims.

## Line 20 retry, 2026-12-24

[Read 11](docs/verification.md#line-20-peer-and-read-11-2026-12-24)
passes fast and delayed with external modem leads and PCF 2 service.
Keep make replay-activate for the disconnected case and make replay-peer
for the retry. Next trace the 06F4 versus 06E8 line 23 report at
Read 12 back through L3 04250 and compare R5 peer and timer behavior.
Live RTL remains at N16A ACTIVE with both links down.

## Line 23 retry and capture end, 2026-12-24

[Read 12 through the last Attention](docs/verification.md#line-23-adapter-check-and-capture-end-2026-12-24)
match in both replay modes with a modeled scanner outage. Run
`make replay-line23`. Keep the healthy scanner as the normal input.
The [isolated R5 reproduction](docs/hercules.md#isolated-r5-line-23-reproduction)
matched Read 12 without a scanner outage. The [first Disable](docs/verification.md#line-23-pending-status-in-stock-r5)
exposes stale LOR carry at 036AA. Stock R5 forces another Disable on
retry. Correcting the selector restores Set Mode and moves the first
channel mismatch to suffix 635, as in connected RTL. Preserve the
injected regression independently.

## Connected Read 12, 2026-12-24

[Corrected R5](docs/hercules.md#corrected-r5-terminal-read-12-2026-12-24)
and healthy RTL agree through 44 bytes and terminal 0D. Run
`make replay-connected` for immediate and delayed DSR on 20 and 23.
Monitor PCF 4/5 now returns to 2 with service on low DSR.
Live RTL remains N16A ACTIVE at Read 10 with both links down.
The full before/after suite and lint passed (build/read12/pre and
post). The single integrated block RAM ROS route controller-real-0sb28y35
used 1273 slices, 3885 LUTs, 1127 registers and two RAMB8BWERs.
Minimum period was 16.092 ns with zero timing errors. Staged sources
and effective ROS matched (build/read12/audit).

## Live connected links, 2026-12-24

[Both links reached IST093I](docs/hercules.md#live-connected-retries-2026-12-24).
Read 12 terminated with 44 bytes and 0D. The passive guest saw no
input for 15 seconds. Only the separate L16A23 inactivation request
produced 51 count 0001 at 84339. The selection was initially recorded only. Full checks and lint passed in build/live12/pre
and post2. No RTL change or route.

## L16A23 inactivation, 2026-12-24

[Selection passed from LOAD](docs/verification.md#inact-selection-from-load-2026-12-24)
and [live](docs/hercules.md#l16a23-inactivation-selection-2026-12-24).
51 released with 0C. Next verify the operator-driven 09 count 0012
at 84347 offline before extending live-select23. IST097I confirms
acceptance only. Keep the passive, stock R5 and outage runs separate.
Full suites and lint passed. No RTL change or new route.

## L16A23 write completion, 2026-12-24

[09 passed from LOAD](docs/verification.md#l16a23-inact-write-from-load-2026-12-24)
and [released live](docs/hercules.md#l16a23-inact-write-2026-12-24)
with 0C and residual 003C. The next unserved command is 03 count
0001 at 84373. Verify it and any subsequent Attention offline
before extending the bridge. VTAM inactivation remains unconfirmed.
Full suites including replay-select23 and lint passed before and
after, with replay-write23 added after. No RTL change or route.

## L16A23 INACT 03 and Attention, 2026-12-24

[Replay from LOAD](docs/verification.md#l16a23-inact-03-from-load-2026-12-24)
and [live NO](docs/hercules.md#l16a23-inact-03-and-attention-2026-12-24)
passed 03 status 0C, line 23 Disable and Attention 80. The next
unserved command is 52 count 0001 at 84381 in rtl-1i8eej8c.
Verify that selection offline before extending the bridge. VTAM
inactivation remains unconfirmed. No RTL change or route.

## L16A23 INACT 52, 2026-12-24

[Four replays from LOAD](docs/verification.md#l16a23-inact-52-from-load-2026-12-24)
and [live NO](docs/hercules.md#l16a23-inact-52-2026-12-24) passed
52 with 0C, OUTCWAR 4C48 and control 1000. Verify the actual
post-INACT Read 02 count 0FB0 at 84389 in rtl-o2fm0ro1 offline
before extending the bridge. VTAM inactivation remains unconfirmed.
Keep the stock chained Read out of this path. No RTL change or route.

## L16A23 inactivation confirmed, 2026-12-24

[Replay from LOAD](docs/verification.md#l16a23-inact-read-from-load-2026-12-24)
and [live NO](docs/hercules.md#l16a23-inactive-2026-12-24) passed
the actual post-INACT Read with 44 bytes and terminal 0D. VTAM
confirmed IST105I L16A23 NODE NOW INACTIVE in rtl-9zys6fvx.
No command followed at 84397 in 15 seconds. A useful next test is
an explicit reactivation of L16A23 after IST105I in a fresh guest.
Capture its first header before extending replay. No RTL change or route.

## L16A23 reactivation selection, 2026-12-24

[Live ACT](docs/hercules.md#l16a23-act-after-ist105i-2026-12-24)
and [selection replay](docs/verification.md#l16a23-act-selection-from-load-2026-12-24)
passed through 31 release. Promote the offline 09 probe to a
checked replay before serving that write. Require a second IST093I
for L16A23 before claiming reactivation.

## L16A23 reactivation Write, 2026-12-24

[ACT 09 replay](docs/verification.md#l16a23-act-write-from-load-2026-12-24)
and [live Write](docs/hercules.md#l16a23-act-write-2026-12-24)
passed through 0C release with control 2000. Next replay the unanswered
03 at 84431 from rtl-as8o0t6w and check for Attention before extending
the live boundary. A second IST093I for L16A23 remains outstanding.

## L16A23 ACT 03, 2026-12-24

[Replay](docs/verification.md#l16a23-act-03-from-load-2026-12-24)
and [live capture](docs/hercules.md#l16a23-act-03-and-attention-2026-12-24)
passed through 03 status 0C and Attention 80 release. Next replay
32 count 0001 at 84439 from rtl-grssypdw with uninterrupted LOAD.
Verify L3 selection, control and release before extending the bridge.
Reactivation still requires a second IST093I for L16A23.

## L16A23 ACT 32, 2026-12-24

Replay and isolated live selection passed with 0C and control
3000. Preserve build/act32 and rtl-29zu8n57. The next step is
the unanswered live ACT Read 02 count 0FB0 at 84447 from LOAD.
Require a second IST093I L16A23 ACTIVE to establish reactivation.
See [live evidence](docs/hercules.md#l16a23-act-32-2026-12-24).

## L16A23 reactivated, 2026-12-24

[ACT Read replay](docs/verification.md#l16a23-act-read-from-load-2026-12-24)
and [isolated live verification](docs/hercules.md#l16a23-reactivated-2026-12-24)
passed through the second IST093I L16A23 ACTIVE with simulated
leads. Preserve build/act02 and rtl-ys8jepcc. The 15-second
observation ended at 84455 with no pending command. Further channel
work needs a new live stimulus and capture after this milestone.
