# CCU through N16A load

For the current Type 2 scanner see [BSC operation](type2-bsc.md) and
[remediation status](rtl-remediation.md). The dated modem, SDLC and
023 experiments below describe earlier revisions. In particular,
first SYN service, DCD-triggered PCF 2 and serialization starting
at PDF have been superseded.

[Verification and reproduction](verification.md) · [Instruction coverage](instruction-set.md) · [ISE results](resource-usage.md)

rtl/ccu.v is a synchronous multicycle Verilog core. It implements the group 0 path for 256 KiB storage. Eight 18-bit registers include the byte-addressed IAR in R0. C and Z are independent. The first IPL phase is represented by synchronous LOAD clearing this group and flags. Hold LOAD for a rising edge with other transactions quiescent. Tie preload low for normal operation. While copying, the ROM drives 512 byte writes from address zero upward. The first fetch occurs after the final acknowledgement at level 1 with R0 = X'10'. Preload bypasses only the copy. The synchronous block ROM uses 256 big-endian words. LOAD primes word zero on its rising edge. Each acknowledged odd byte advances the ROM address, so both byte lanes use the same registered data and a stall preserves it. The copy preserves the unused byte lane on each write, whereas IBM describes an intermediate zero in the low lane on the first write (Vol. 1 p. 186). No simultaneous panel or channel access is modeled.

## IBM machine cycles

The high bits of the state register identify the cycle in Volume 1, 6-050 (PDF p. 66). The low bits sequence FPGA work inside it. In a waveform, sample machine_cycle before a rising edge. If cycle_end is set after the edge, that cycle completed, even when the next cycle has the same code. Bus wait clocks extend the active cycle. They do not generate idle cycles. This is the boundary for future arbitration.

| Code | Cycle | Implemented work |
|---:|---|---|
| 0 | Idle | Fault hard stop or wait for an unmasked request after EXIT. |
| 1 | CS1 | One acknowledged bootstrap byte, 512 consecutive cycles |
| 2 | CS2 | Reserved for paired panel operations. ROS load uses CS1 alone. |
| 3 | I1 | FETCH then EXEC, with IO handshake when needed. Computes effective addresses. |
| 4 | I2 | LH, STH, IC, STC, ICT, STCT, BAL/LA operand, BALR sequential read, L extension at EA, ST low halfword at EA+2 |
| 5 | I3 | L low halfword at EA+2 or ST upper halfword read, merge byte X and write at EA |

The detailed instruction charts on PDF pp. 100, 103, 111, 127–130, 147 and 154 determine the sequence. Page 66 omits LH and STH from its I2 list. The specific RS description on p. 111 and the operation charts include I2. The RTL follows those charts. Each instruction store cycle has two bus transfers, an A read and a C write of both lanes. See the [ALD comparison](ald/README.md#phase-7b-results-and-timing). The design omits the original A–F timing pulses, bridge storage delays and internal gate implementation.

FETCH reads one halfword and advances R0 by two. EXEC decodes and either retires or dispatches storage or external I/O. The retirement edge commits register changes. Sample pc, ir, level, grp, carry and zero after that edge. The inspect mux selects any active register without advancing the clock. BAD holds fault and the offending instruction until LOAD. The testbench fails on a fault during bootstrap.

## Transactions

* req is valid with an even 18-bit byte address. be=00 reads rd[15:0]. On writes be[1] enables wd[15:8] at addr and be[0] enables wd[7:0] at addr+1. The responder completes one transfer per rising edge with req and ack asserted. Adjacent transactions may keep req asserted. Wait states leave address, enables and data unchanged. The memory model implements 256 KiB, independent of SRAM part or timing.
* ST reads and replaces the low halfword then reads and merges two extension bits into the upper halfword. STC and STCT merge the character with the retained byte. Keep ownership through each read/write pair to avoid competing writes. During IPL the adapter finishes its writes before the loader executes ST.
* io_req and io_ack use the same handshake. io_write selects output. port_no is seven bits. The 18-bit internal data path preserves register width. Register aliases below X'20' do not use the external bus.
* Only the observed level 1 to level 3 transition is implemented. General arbitration, storage checks, parity and panel control remain open. Timing within each machine cycle depends on storage latency.


## Type 2 IPL integration

rtl/ipl.v connects the CCU and rtl/ca2.v to one storage port. The CPU
gets first choice of free cycles. A pending adapter request holds its
grant until acknowledgement. Control-word fetches use two aligned reads
and each incoming byte uses one enabled lane. The adapter buffers one
byte and advances its address and residual only on acknowledgement.
This models the transfer effects of cycle stealing without assigning IBM
subcycle timings or implementing general priority arbitration.

Volume 1 p. 190 and volume 2 pp. 16, 38–40 describe IPL selection and
control-word service. The level 1 bootstrap polls a level 3 request on
77 bit mask 0008. OUT 57 with 0088 requests the initial program interrupt,
193E clears it and enables IPL. Write IPL raises a new request. OUT 50
sets INCWAR, OUT 57 with 0018 releases selection, and channel stop
raises the data/status request. The loader releases it after OUT 54.

R5-specific choices follow i3705_Eregs.h, i3705_cpu.c (IN 76 and OUT
57), and i3705_chan_T2.c (send_carnstat, exec_pci and Write IPL).
Interface A is enabled, system reset is initially set, and Sense reports
02. Like the headless baseline, IN 76 reads zero because the CPU
rebuilds it despite the adapter thread's startup 0400. Register 70
reports 128 KiB for N16A. The storage port retains 18-bit addressing.
Only observed input fields are modeled. Other inputs default to zero.
The adapter accepts the single 8xxx IPL word without requiring software
to set INCWAR valid, matching R5's implicit valid latch. Test I/O and
Sense complete locally. Device end adds channel end in the R5 response.
The request stays pending until software acknowledges it. These choices
reproduce the socket exchange and do not establish physical channel
timing, chaining, tag attention or general interrupt behavior.

## Write Break

Volume 2 pp. 9–20 and 38–40 describe inbound control-word service.
For this single unchained 8xxx format, OUT 50 supplies the address
and OUT 55 mask 2000 marks it valid. The first acknowledged halfword
consumes validity. Each read advances INCWAR by two. The two address
extension bits come from the first halfword. Only accepted storage
writes advance the 18-bit pointer and decrement both counts.

The R5 socket model follows i3705_chan_T2.c lines 887–915, 949–974,
1031–1056 and send_carnstat. Unlike 05, 09 sets active and Write
Break Remember without requesting selection service. It waits for
validity. At transfer completion a nonzero residual sets channel stop
and the adapter requests level 3 via IN 77. Level 1 polls this request.
OUT 57 mask 0002 clears stop and 0010 releases the request. The
adapter keeps the command and Remember visible through status
backpressure and clears them on acceptance. The next command can
then use the newly prepared control word. The loader stays in level 1 during Write Break. General command chaining and zero override remain open.

## Ordinary inbound Write

CA2 latches command 01 separately from 09 and 05. It presents 0100
at 5A and 4000 at 5C, with active set and Remember clear in 55.
It waits for software validity without a selection interrupt. The
same two CW reads and byte-wide writes serve all three commands.
For 01 the completed fetch sets 5C mask 0020 (inbound CW). R5 sets
this during CW processing at i3705_chan_T2.c:977. Its snapshots
only bracket the transfer. Earlier modes retain their existing
visibility of that bit at transfer end.

The last acknowledged byte raises the level 3 request even on
exact exhaustion. Only a remaining CW count sets 55 mask 0020
(channel stop), following R5 lines 1031–1056. The loader still
executes at level 1. OUT 57 releases status after software rearms
the next CW. DMA to low storage changes the RAM copy of maxiROS.
The synchronous CCU ROM remains independent.

## Second ordinary Write

The same CA2 path fetches 8800 0200 in two halfwords at 0400
and 0402 (SY27-0107-6 volume 2, pp. 9–20 and 38–40). On selection
IN 55/5A/5C read 2100/0100/4000. The inbound CW consumes validity and sets
5C mask 0020. The final acknowledgement at 003FF requests service
with pointer 00400, residual zero, INCWAR 0404 and control zero.
IN 55 reads 0100 without channel stop. Level 1 rearms INCWAR at
0400. After release IN 55 reads 2101, with 5C still 4020.

## Third ordinary Write

The host chain field is 00. Adapter CW mask 1000 keeps INCWAR valid
across a storage segment (SY27-0107-6 volume 2, pp. 9–20 and 38–40,
and R5 i3705_chan_T2.c lines 949–1056). Selection starts with IN 55
at 2100. Fetching 90A1 retains mask 2000 and leaves IN 55
at 2100. Each acknowledged byte decrements the host count and the
current CW residual. At 1FFFF the pointer advances to 20000, the
residual reaches zero and 01D8 host bytes remain. CA2 fetches the
next CW at 0404 without accepting data, requesting service or
writing to 20000. IN 5C stays 4020 throughout this fetch.

Fetching 8760 consumes validity. IN 55 returns to 0100. The final
acknowledgement leaves INCWAR 0408, control zero, pointer 00600 and
residual zero. CA2 requests service with IN 5A at 0100. Mask 0020 in
5C indicates an inbound CW. The channel stop bit in 55 stays clear.
LOAD clears both the chain and inbound indicators.

Both ordinary Write and Write Break can end short in a chained
inbound CW. Channel stop indicates a nonzero residual. For example,
the 023 TSO branch transfers 23 bytes under 9139 at 5850, leaving
55 bytes. The next 09 uses a new CW. A later 98-byte Write Break
uses 78 bytes under 9139 at 5860 and 20 under 9161 at 5864. The
second pointer comes from memory, not from an assumed contiguous
buffer. The adapter rejects zero counts, outbound CWs for an inbound
transfer, unsupported zero override cases, an ordinary Write ending
exactly on a chained boundary and terminal CWs shorter than the
remaining transfer.

## From the last block to the first level 3 release

The inbound pointer and INCWAR are independent 18-bit registers. At
the 64 KiB crossing, the loader's ST changes the extension field of
the CW. The full-block sequence ends at 13A00. The second Write Break
uses the next 512-byte CW but stops after 128 bytes. IN 59 returns
13A80 and IN 58 exposes the pointer extension in the low two bits
alongside interface A (0009). R5 updates those bits on IN 59. The RTL
exposes them combinationally, equivalent for this pair of reads.
The loader records the end address and prepares a four-byte CW.

The last ordinary Write leaves INCWAR 0404 and control zero. The
request stays asserted while the loader reads the entry word, restores
the displaced third block prefix and clears free storage. NCP starts
in level 1. OUT 57 with 0088 selects CA1 and requests program service.
OUT 56 with 3001 resets control validity bits 3000. Neither releases
the request. The snapshot columns in trace_A.log place 3001 at 56
and 0018 at 57. See i3705_Eregs.h and i3705_cpu.c OUT 56/57.

OUT 7E sets the level 3 mask and OUT 7F clears it with bit 0010.
EXIT retires before a pending unmasked CA request enters level 3
at 00100 with group 1. The core uses a working register array and a
group 1 bank initialized by LOAD. It does not resume level 1, model
nesting or schedule other levels. The level 3 handler reads 0901
at 55 and outputs 8400 at 54. OUT 57 with 0018 resets the interrupt
and allows the response. As in R5 send_carnstat, device end implies
channel end. Attention stays in the returned status byte (8C) on
the bus. No unsolicited tag transaction is needed for this exchange.
The adapter holds the response through backpressure without rearming
INCWAR. A CPU store immediately after release may complete during
that wait. The bench checks it separately.

The CCU executes the scanner and utility OUT instructions encountered
on this path. Unmodeled peripherals have no side effects. Interrupt
handling here covers the observed CA request at EXIT only. The first
31 header ends this experiment before command acceptance.

## Scanner enable during CXFINIT

rtl/ipl.v multiplexes SYSMCHK ahead of CA2. LOAD clears BAR, test mode
and the program-check latch. OUT 40 stores BAR. OUT 79 uses bits 0020
and 0010 for test mode set/reset. For the observed OUT 43 enable word
4206 in test mode, missing csb1_present or an odd or out-of-range BAR
(outside 0840–08BE) latches 1000 on IN 7D. OUT 77 bit 0004 clears it.
Drive the presence strap high for the one-block lab. rtl/controller.v
exposes it for synthesis. This limited model covers the generated probe.
It does not implement other enable commands, independent reset via
4000, check-stop/re-IPL outside bypass, actual scanning, line priorities
or ICW service. See SY27-0107-6 vol. 1 PDF pages 28 and 173 for check
handling outside this experiment.

R5 i3705_cpu.c around lines 2070, 2126 and 2310 maps IO_par_chk to
1000, assumes scanner 1 installed and raises checks on accesses to
other scanner ranges. It does not validate successful physical enable.
The absent-block test varies only a bench input. See
[startup validation](verification.md#n16a-startup-validation).

## Initial test hard stop

SY27-0107-6 vol. 1 PDF page 175 defines OUT 70 as a hard stop.
The operand bits are ignored. IPL is required to resume adapter
operation. IN 70 is a different operation and reports the configured
storage size in rtl/ca2.v.

In the pinned R5 i3705_cpu.c around lines 2296–2301, OUT 70 with
bypass_CCU_check off prints the displays, sets pgm_stop and exits
instruction execution with SCPE_STOP. The adapter's 05 handling
in i3705_chan_T2.c around line 895 requests channel service. A host
socket write alone does not demonstrate that SIMH resumed the CPU.
In the [stopped retry](hercules.md#what-the-repeat-ipl-establishes)
the adapter waits for CPU service before receiving data. Hardware
requires IPL for recovery. The precise reset sequence triggered by
a channel command alone still needs hardware documentation.

In rtl/ipl.v the CCU receives I/O acknowledgement for this OUT.
No hard-stop latch prevents subsequent fetches. In the exploratory
replay, 004F4 executed before CA2 rejected a later control word.
Addressing the CA2 length check alone would leave this earlier CPU
difference unresolved. See [the comparison](verification.md#initest-comparison).

### Earlier adapter readback check (baseline RTL)

The [executed RTL path](instruction-set.md#initest-validity-branches)
enters the error handler before OUT 70. SY27-0107-6 volume 2 PDF
page 23 defines IN 55 bits 0.2 and 0.3 as INCWAR and OUTCWAR valid.
rtl/ca2.v stores OUT 55 in control but builds those input bits from
chained and constant zero. This explains the missing 2000 bit in
0121 after OUT 55 writes 3050 in this execution.

The [isolated R5 traces](verification.md#isolated-r5-readback) show
input/output 55 changing from 0121/1000 to 0121/3050 at 005F4.
R5 sets output validity on IPL. Fetching the unchained initial CW
clears inbound validity in both banks (i3705_chan_T2.c 953–966).
The CPU writes the output bank without setting the corresponding
input bits. OUT 56 can clear both banks. There is no intervening CW
fetch needed to explain the failed read. RTL also lacks OUT 51
storage, an earlier internal discrepancy at 005F0. Its effect on
this inbound check is unproven. Agreement on 0121 cannot establish
hardware timing.

OUT 71 at 00430 clears display 1. OUT 72 writes FF00 at 0051E
and zero at 00546. OUT 79 is utility control. The zero displays
printed by SIMH therefore say nothing about the saved error word.
The branch at 004E0 would reach 004E2 and skip to 004F4 with mask
20 clear. Here both error and high flags are set and the diagnostic
deliberately stops. The advanced IAR is not a fetch at 004F4.

### Type 2 validity timing

Primary source is the local SY27-0107-6 volume 2. Page numbers below
count PDF pages from one.

* Pages 16–17 (through 9-100) and 25 require selection by OUT 57
  (0008 for CA1) and a pending adapter L1 or L3 request, diagnostic
  wrap or CE jumper for normal register access. Selection alone is
  insufficient. With selection but no access condition, ordinary
  outputs are ignored and inputs can cause an I/O check. The model
  does not enforce this. Both adapters can operate independently.
* 9-110/120 load the inbound/outbound addresses via OUT 50/51.
  9-180 (page 23) explicitly assigns **set** to OUT 55, **reset**
  to OUT 56 and readback of that CACR to IN 55. Bits 0.2/0.3
  (2000/1000) indicate valid inbound/outbound addresses below 64 KiB.
  No address write is documented as setting validity. Separate set
  and reset imply preservation on zero set bits. The old RTL replaced control.
* 9-330/340 require software to initialize INCWAR and set validity
  on Write IPL selection. Resetting the L3 request (OUT 57 mask
  0010) starts the two cycle steals (page 16). Automatic validity
  on 05 is a model shortcut. Ordinary Write/Write Break and Read
  require the respective validity at decode (9-400/440). Missing
  validity yields unit exception, unlike the RTL inbound wait.
* 9-280 and the fetch diagrams on PDF pages 45 and 50 show chain
  inhibiting reset of the corresponding latch during fetch. Thus
  expect an unchained fetch to consume only its direction. Chain
  continues at zero count. Zero count override can instead wait for
  software to rearm. Neither the precise reset edge nor concurrent
  set/reset priority follows from these diagrams.
* 9-380 and page 25 distinguish channel stop from ending status.
  OUT 57 mask 0002 clears stop/disconnect to permit interrupt reset,
  0004 clears the selective/system reset indication. Neither bit
  is described as clearing validity. No general validity clear at
  stop, deselection or status acceptance was found. Exact reset
  fan-in needs the latch logic. See also [IPL reset](hercules.md#retry-and-restart-boundaries).

### Implemented validity timing

The two control flip-flops at bits 13 and 12 drive IN 55 directly.
OUT 55 ORs the validity mask and replaces other modeled control bits.
OUT 56 selectively clears validity. OUT 50/51 store independent 18-bit
addresses without arming them. IN 50/51 return the stored values.
LOAD overrides all events and clears both addresses and both latches.
The acknowledged first CW half consumes inbound validity if unchained,
even over simultaneous software set. A chain preserves validity and
uses a separate continuation bit at residual zero. Stop, deselection,
status acceptance and OUT 57 reset-indication clear preserve validity.
Outbound DMA and exact QH005/CU010 priorities remain unimplemented.

The lab ROS reads 55 at 00176, writes 01FA to 50 at 00188 and
releases with 0018 at 00192 without OUT 55. Implicit IPL arming now
occurs on that release edge as CW1 starts. Arming on command acceptance
instead exposed 2100 at 00176 against the NCP capture's 0100, changing
R1 until IN 5C at 0017C. Ordinary 01/09 wait for the inbound latch.
At the diagnostic stop, 3050 becomes visible immediately as 3121.
See [replay results](verification.md#initest-comparison).

### Hard stop and priority update

GC30-3004-6 §§5 and B-42 specify a latched OUT 70 stop with reset
and IPL. The operand is ignored. The acknowledged instruction retires
once and leaves R0 at the following halfword. HALTED holds the PC and
IR, suppresses new CPU requests and blocks channel handshakes until
LOAD. A change to bypass or a new interrupt cannot restart it. The
bypass input and test-mode OUT 79 bits 0008/0004 follow the R5
interpretation for diagnostic use. Appendix B-45 describes bypass of
CCU checks. Its applicability to explicit OUT 70 is less certain.
There is no physical panel START or general adapter reset sequencer.
The model does not cancel a DMA operation already in flight.

GC30-3004-6 chapter 2 figure 2-3 and chapter 5 motivate the priority
bench. Level 1 starts at 00010. On EXIT the scheduler considers
diagnostic L2, CA or PCI L3, PCI L4 and background L5 in that order.
OUT 7E sets masks and OUT 7F clears them (0020,0010,0008,0004).
OUT 7C/7D request L3/L4. OUT 77 clears these with 0020/0002 and in
test mode sets or clears L2 with 0200/0100. IN 7F reports these
three software requests. External CA IRQ remains on IN 77.
An interrupted level stays entered. The register bank retains R0–R7
and C/Z on a group change. Fresh entry vectors are 00080, 00100 and
00180. L5 uses group 3 R0. L1 and L2 share group 0. Arbitration
at retirement keeps an outstanding fetch stable. Interrupt sources
outside this subset, precise machine-check behavior,
and full utility register semantics remain open.

IN 70 reports STORAGE_KIB times 16 per GC30-3004-6 Appendix B.
The integrated controller selects 256 KiB. The IPL simulation defaults
to the existing 128 KiB lab report. Storage ports remain 18 bits for
all settings. Smaller configurations test reporting, without modeling
out-of-range physical storage exceptions.

### Extended test and activation

A level 5 privileged I/O attempt suppresses the external transfer and
requests L1. IN 7E reports 0020. The entry store at 00010 exposes the
lagging IAR. The interrupted group preserves the advanced IAR. OUT 79
and IN 79 handle the level 5 flags. EXIT at level 5 requests supervisor
service at level 4, cleared by OUT 77 bit mask 0001. The interval input
is a synchronous pulse supplied externally (nominal 100 ms per
GC30-3004-6 chapter 5). Outside test mode it requests level 3, indicated
by IN 7F mask 0004 and cleared by OUT 77 mask 0040. The integrated
wrapper needs a board timebase.

For selection-only 31/32/51/52, IN 5C reports 0008 and IN 5A holds
the command in the high byte. There is no DMA. This follows the R5
Type 2 command switch and comm3705.c selection-only handling. The
channel supervisor at 06F4E selects the adapter, reads 55/5C/5A and
programs the CW pointers. OUT 54 latches status and OUT 57 releases
it. OUT 55 mask 0200 requests Attention service with Channel Active
clear. On release the response has response_tag asserted. Read 02
fetches the outbound chain through OUTCWAR. response_data qualifies
each byte. Chained OUT STOP returns 0C retaining validity, terminal
completion requests CPU service. Only the exercised ordinary outbound
CWs are supported. Invalid direction, unsupported flags, zero length
and a CW longer than the remaining host count fail closed.

### Diagnostic register and Attention updates, 2026-12-24

The idle selected CA recognizes OUT 58 bit 1.7 independently of
the wrap bus write. The internal tag sequencer advances on OUT 5B.
See [register limits](diagnostics.md#x403-model-boundary). CSB1
provides a diagnostic L1 source to the CCU and ten stored ICW bits
at 0840. IN 76 identifies the request independently of ABAR.

For idle Attention, the adapter waits for the existing PCI request
to clear, then enters REPLY directly. It holds the tag response until
accepted. A second interrupt here previously caused NCP to report
a spurious request and queue an extra error record.

### Line 20 modem interface

The controller and ipl ports line20_dcd and line20_dsr take active-high
levels synchronous to clk. Synchronize physical leads outside this core.
The output line20_dtr clears on LOAD and completed Disable and sets on
completed Set Mode for ABAR 0840. Other interfaces see idle leads.
Following pinned i3705_scan_T2.c, PCF 2 waits without carrier even if
DSR is high. With carrier it sets SCF 08 and service 40, retaining PCF 2
until ready or advancing to 4 with DSR. The existing ICW interlock and
single outstanding L2 request apply. This models entry to flag monitoring.
SDLC reception, RI and general modem status changes remain open.

### Scanner enable and terminal override

Drive scanner_run high for normal operation. Low inhibits new ICW
completions and DTR changes while preserving any pending service,
CCU access to ICWs and independent interval requests. Both 0840
and 0846 have independent synchronous DCD/DSR inputs and DTR
outputs. PCF 1 raises DTR, F lowers it, and 2 requests service on
carrier and advances to 4 with DSR. On these two interfaces,
monitor PCF 4 or 5 with low DSR requests service and returns to 2,
preserving DTR and the latched carrier bit. High DSR leaves the
monitor idle in the absence of data. IN 40 acknowledges the owner.
The scanner waits for L2 exit and a clear ICW service flag before
servicing that interface again. This subset does not implement
BSC character exchange or SDLC frames.

CA2 accepts zero override on a terminal inbound 09 when the host
count is shorter than the CW. IN 55 bit 4000 reflects the override
during transfer and clears at channel stop before IRQ. Chained
override and override count exhaustion remain unsupported. The
latter needs an intermediate interrupt and rearm.

### Operator reactivation after IST105I

The NO guest runs a second Hercules command script seven seconds
after requesting INACT. The bridge creates that script only after
the 706th post-load bus byte and a console match for IST105I on
L16A23. The simulator can stop at Read release for observation or
continue through ACT selection. The new 31 reuses the initial L3
selection path, restoring INCWAR 5850 without a scanner interrupt.
The operator delay runs in guest wall time. It does not advance the
simulated interval timer.

The optional ACT 09 continuation uses the chained inbound CW 9139
at 5850. Its chaining bit retains control 2000 when the host stops
after 18 of 78 bytes. The earlier INACT Write uses terminal A139
and clears inbound validity. Neither path requires a scanner outage.

ACT 03 completes in CA2 while L3 exits the preceding Write. The
subsequent scanner enable and Attention are separate from that
automatic 0C. The bench counts fresh line 23 owner and status reads
for the simulated DSR delay on re-enable. The Attention handler
reads 2801 on ACT and 0801 on INACT because ACT retains inbound
validity. Both paths use the same ordered L3 service check.

ACT 32 shares the twelve L3 selection operations with INACT 52.
With inbound validity retained, IN 55 reads 2101 and IN 5A reads
3200. OUT 51 selects 4C48 and OUT 55 sets 1000, bringing control
to 3000. No data moves during selection. Both line interfaces
keep DTR and simulated DSR asserted through release.

The ACT Read uses outbound CWs 1070/4C35 and 4041/3CF6 at
4C48 and 4C4C. The odd first address selects the low byte.
After 28 bytes the terminal CW clears outbound validity as its
high half is accepted. Control falls from 3000 to 2000 before
the low half is fetched. The last 16 bytes come from 13CF6–13D05,
reusing the ACT Write buffer. Release leaves pointer 13D06 and
INCWAR 5854. INACT instead finishes with both validity bits clear.

## SDLC on interface 020, 2026-12-25

The controller exposes synchronous NRZ data and clock enables for 020.
Assert line20_bit_tick for one system clock at each transmit bit time,
sample line20_tx with line20_tx_valid, and provide receive data on
line20_rx_tick. Supply synchronous CTS, DSR and carrier. Physical clock
recovery, asynchronous pin synchronizers and NRZI are outside this model.
The original DTR logic is independent of RTS.

GC30-3004-6 sections 5-6 and 7-20 through 7-23 govern the split.
A completed LH captures the seed and an external OUT captures the low
data byte at levels 1–4. IN 7C returns reflected SDLC accumulation
(polynomial 8408), IN 7B the A001 BSC calculation. NCP chooses the
seed, complements the two transmitted FCS bytes and tests the received
residue. The R5 CPU's constant F0B8 would defeat this test. For C1 93
the RTL inputs at 0EA4 are D802 and 85D8. NCP emits 27 then 7A.
R5 emits 47 then 0F. The simulation adapter checks each transmitted FCS
before translating the transport marker and regenerates FCS on receive.

At 0211C level 3 selects 0840. At 02148 through 02162 it clears the
mode, writes SDF 003, puts a flag into PDF and selects LCD 9 PCF 8.
The scanner asserts RTS and waits for CTS. On transfer to the shift
register it copies SCF bit 7 to bit 5, sets service, advances to PCF 9
and requests level 2. Thus first IN 44 reads 4D7E, versus R5 497E.
See GC30-3004-6 7-20 for the remembrance bit. IN 40 acknowledges
the owner, OUT 44 resets the interlock. A waiting CCU retains the
last level number after EXIT. The scanner distinguishes WAIT_IRQ from
an executing level 2 so another character can wake it. Bits leave low
first. The serializer carries the ones count between bytes and bypasses
insertion for raw flag bytes. PCF C drops RTS after drain. Back-to-back
frames use NCP's rewrite from D to 9, with RTS held.

On receive, LCD 8 PCF 5 detects a flag, advances to LCD 9 PCF 6 and
requests service without PDF interlock. Data advances to 7, with the
closing flag returning to 6. The receiver removes stuffed zeros, detects
seven ones, and holds one event pending the scan slot. This is a subset.
The dedicated shifters do not implement general SDF preload/readback,
all turnaround variants, or full modem, underrun and retry behavior.
The Type 2 ICW store, scan, and Level 2 service live in
`rtl/scanner.v`. It instantiates `rtl/sdlc_line.v` for 020 and
`rtl/bsc_line.v` for 023. Each line has independent modem leads and
bit enables. The BSC transmitter uses the shared serializer in raw
mode, and its receiver hunts for EBCDIC SYN before delivering bytes
through the scanner.

### Historical second-line prototype

The separate build/pu20/both/ipl.v prototype adds a second shifter
with stuffing bypassed for LCD C. It shares the rotating scanner,
owner, interlock and Level 2 service with LCD 9. It uses the same
bit strobe as 020 and assumes CTS. The receive shift register searches
for EBCDIC SYN (32) at bit alignment, advances from PCF 5 to 7, sets
SDF 004 and delivers one event per subsequent octet until an OUT 45.
This follows the observed R5 BSC path. No EOT, address or poll is
selected in Verilog. The testbench supplies a final character of marks
beyond the peer record, matching the extra FF read by the R5 scanner
on an empty receive queue. Verify this against physical line timing
before integrating. There is no separate BSC overrun handling, clock
recovery or full transparent-mode validation in this experiment.
The FPGA snapshot predates this isolated prototype.

### TSO keyboard branch

The simulation branches at 84531 with the scanner enabled and the 020
clock divider at 5208. NCP continues to run between serial exchanges
and while waiting for Attention. The 2,500,000-clock timer, CCU and
scanner share the simulation clock. Socket reads at expected host
transactions still block simulation. This is a bounded test, with no
general interactive idle loop.

For TSO, SerialPeer compares outgoing frames against ordered R5
turns after checking flags, stuffing and each FCS. Identical idle
polls can repeat. After NOTIFY, an extra RR 31 gets RR 11 because the
controller receive count wrapped at UNBIND. In live mode the peer
passes the expected length to the bridge for TCP framing and keyboard
scheduling. Only data received from i3274 can reach the scanner.
The bridge verifies the transport envelope and the simulation checks
each received byte. In the two-frame reply, remove the internal
47 0F 7E 7E delimiter and independently encode each frame with flags,
bit stuffing and FCS. The single-frame ENTER test stays independent.
See [TSO captures](hercules.md#sdlc-tso-reference-2026-12-25).

The live target models a 336-bit idle turnaround (about 70 ms) before
the controller's NOTIFY. This is a test timing choice, not a measured
modem delay. The time advances with scanner_run high, without clocking
any received bits until the reply begins. It separates UNBIND from
NOTIFY at the channel and reproduces the first R5 capture's ordering.
At zero delay both reached the same Read chain. The earlier live guest
rtl-dw69rgw8 then sent the 43-byte SSCP Write before the second BIND,
and the checker stopped before answering that Write.

## Integrated BSC on 023, 2026-12-25

The controller exports independent 023 CTS, bit clock enable, RTS,
serial TX/valid and RX/tick pins. LCD C uses a separate raw serializer.
PCF 8 requests RTS, 8/9 take PDF under CTS and PCF C drains into
receive state 5. The shared scanner grants one owner at a time.
The sliding LSB-first receiver delivers SYN itself, then full bytes.
PCF 5/7 service sets SCF normal character service and PCF 7. A pending
character survives an overrun and the receiver hunts again. Loss of
carrier, DSR, DTR, transmission or rewriting the line's PCF clears
receive state. No dedicated overrun indication, underrun interrupt,
clock recovery or independent timeout circuit has been validated.

The software selects the line and supplies every control character,
address, text byte and check byte. R5 i3271_cc.c checks transmitted
text and computes the returned block check. The independent Python
checker starts at zero, uses reflected A001, excludes initial STX
and includes ETX, low byte first. SDLC stuffing and FCS are bypassed
in BSC mode. R5 proc_LIBtdata omits PCF 8's first AA. The serial EOT
after output has **two** AA bytes, so one survives on TCP. The SIMH
PCF 7 path supplies FF for both final and empty library returns.
The simulation supplies one byte of marks beyond the TCP PAD.
This is compatibility evidence, not a physical modem measurement.
Transparent text, ETB, retries and malformed line recovery still
need independent end-to-end coverage.

## BSC recovery experiments, 2026-12-27

The offline peer in sim/assignment.h can vary CTS and the first
selection ACK0, damage an incoming BCC or return NAK on output.
NCP decides whether to acknowledge or retry. A complete byte-for-byte
match of the serialized block is required on output retry. The peer
changes only its own traffic and the comparison copy of one report
address. The CPU, guest images and captured vectors are unchanged.
All experimental modes reject live operation. CPU comparison ends at
LOAD release and scanner_run stays high throughout connected operation.

The scanner handles bit phase and character service. A separate
unselected 3271 monitor test interprets DLE sequences outside RTL.
See [modem and transparent checks](type2-bsc.md#modem-and-transparent-traffic-checks-2026-12-27)
and [offline timing results](verification.md#bsc-response-variants-2026-12-27).
