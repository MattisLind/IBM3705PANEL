# From the ALD reference to a cycle-faithful 3705-II

Review of the working tree on 2027-01-02, based on commit `2202a4d` with local changes.
The proposed target is the local 3705-II, 256 KiB installed, CA2, Type 2
communications scanner and four configurable serial connectors described in
[PLAN.md](../PLAN.md). Keep the 128 KiB IPL fixture. Confirm the fitted
switch legends, line sets, options and rate selections against the machine
before declaring coverage. This is an implementation plan. Only the baseline
commands below exist today.

## Evidence and limits

I reran the following checks from the repository root.

```sh
make -s check-ald-compare-strict check-ald-compare-stalls test-ald-compare check-ald check
```

| Area | Measured today | Remaining question |
|---|---|---|
| CCU | All 13 RAM programs agree on 85 instruction executions, 108 IBM cycles per model and nine writes, with immediate and one-wait responses. The comparator checks PC, OP, R0–R7, carry, zero, I1/I2/I3, word addresses, data and transaction order. | These are selected executions, not a count of distinct opcodes. Priority, special registers, checks and concurrent device traffic need paired runs. |
| Timing | The [comparator](../scripts/ald/compare.py) samples 16 ALD phases per cycle. It maps accepted RTL reads and writes to ideal A and C windows using beat number and wait count. | This mapping cannot detect a physical phase offset inside the synthesized controller. RTL clocks per cycle vary. |
| LOAD | Native ALD cold and warm runs pass with immediate and delayed service. Delayed service matches 485 R5 PC/opcode pairs. Both reach the payload at 0040C. Production replay separately passes 479 and 485 retirements. | R5 is a third reference. There is no paired comparison of the entire panel sequence, storage steals and channel handoff. Both IPL models use RTL CA2. |
| Arbitration | [ipl.v](../rtl/ipl.v) gives DMA free CPU slots and holds a stalled transfer. The native machine uses free T0 slots. | Neither demonstrates IBM priority under simultaneous requests. RTL reserves CS2 and uses CS1 for copy. |
| Operator panel | Native LOAD exercises a subset of AP and CU. The hybrid model checks selected indications. [controller.v](../rtl/controller.v) takes LOAD and check bypass, fixes inspect at zero and leaves most probes internal. | No complete synthesizable operator interface or comparison of stopped operations, clock step or lamp updates. |
| Scanner | Production tests pass selected modem, service, ICW, SDLC and BSC cases. [scanner.v](../rtl/scanner.v) uses a 64-entry rotating store, a shared owner, deferred program writes, SDLC 020 and BSC 023. | No scanner differential result. [The CX bench](ald/scanner_sheets_tb.v) instantiates CX005, CX008 and CX011. The native IPL hierarchy omits CX001–011. |
| Physical I/O | The [Informer SMI bench](../benches/informer213/smi_ipl.v) holds line ticks inactive. BSC exposes mode bits and New Sync. | This bench cannot establish panel or serial operation. Internal bit timing, routing, line drive and physical tests remain open. |

There is no defensible whole-machine accuracy percentage. Report passing cases,
first mismatching phase, unobserved functions and assumptions separately.
Keep Phase 7B strict while adding comparisons. Use the IBM drawing margins,
maintenance charts and known machine behavior to resolve disagreements.
Retain each discrepancy as a failing directed test until the evidence identifies
the correction. Keep ALD wiring and RTL decisions independent.

## 9A. Establish one timebase and paired IPL traces

1. Extend [the existing fixtures](ald/README.md#phase-7b-results-and-timing)
   to replay the same panel contacts, installed options, channel commands and
   line events into separate memories. Record inputs with their IBM time.
   Keep the reference passive. Initially align host actions to CA2 ready and
   record elapsed times too. Repeat with fixed-time stimuli to expose drift.
2. Start the new comparison at LOAD. Check countdown and reset sequence,
   512 CS1 byte transfers including preserved lanes, first vector at 00010,
   execution through OUT 57, control words, 14 payload bytes, status 0C and
   terminal branch. Compare actual addresses and I/O values, first-fault
   state, level/group, flags and writes. Account explicitly for the panel
   countdown absent from RTL and the two different DMA bridges.
3. Give RTL a selectable real-time scheduler. The current FET reference
   advances A–D, each T0–T3, at 62.5 ns per phase, 1 µs per machine cycle.
   Prefer a verified integer multiple of 16 MHz for phase enables. A 25 MHz
   clock alone cannot place uniform 62.5 ns edges. Check PLL options and
   routed slack before choosing a system clock. Use synchronous enables.
   Distinguish machine time, panel scan time and independent line time.
4. Sample actual RTL request, address, data, capture and commit edges against
   that timebase. Preserve the fast simulation mode. Make memory deadlines
   explicit using the [frame contract](ald/storage-interface.md). Buffer
   variable-latency SRAM behind the adapter. Report any missed deadline,
   duplicate write or extra wait. Never hide it by stretching the reference.
   Compare A reads, C writes and D reset first, then OP, SAR, SDR, local-store
   write, interrupt acceptance and stop points. A physical SRAM pin need
   only meet its own interface timing.

**Exit test** — proposed `check-ald-ipl-compare` and `check-ald-phase`.
Report the first differing run, PC, I/CS cycle, ABCD.T, event and both values,
with paired traces. Inject a one-phase error and require detection. Keep
logical and real-time results separate until both pass.

## 9B. Shared priority and maintenance cycles

Build this before treating a panel stop or scanner interrupt as verified.
Trace CP001–007, CC002–008, CQ001/002, CU011 and CU013–015 and the applicable
AA/AB cables. Separate a program priority request from a storage steal.
Connect one shared register set and memory port per machine. Implement the
documented bid, grant, interlock, CS1/CS2, release and resume rules in RTL
after the ALD fixture demonstrates them. Include level 1/2 shared registers,
saved conditions, mask changes, higher-level interruption, EXIT, wait and
hard stop. Connect CK fault reporting, check reset, address exceptions and
installed size via AJ002/CM002. Qualify protection keys by installed option.

**Exit test** — `check-ald-arbitration`. Sweep the arrival phase of panel,
CA2 and scanner bids around I1/I2/I3, reads, writes, stop and reset. Verify
owner, accepted request, level, first handler address, saved state and exact
resume point. Check one completion per request and no torn read/modify/write.
Replay the four native LOAD cases and Phase 7B under contention.

## 9C. Front panel with the original operator behavior

Develop the panel reference and board adapter in parallel with 9B. Keep
three separately testable units.

| Unit | Implementation and evidence |
|---|---|
| Simulation reference | Join AP001–015, CG001, CS001, CU004, CK and CP display/check paths, DF003–DM003 and DN004/005/DQ004 to the executing machine. Replace fixed process/status ties with contact inputs. Reuse the native LOAD path and the existing display sheets. Trace each remaining function to both drawing margins. |
| Synthesizable panel controller | Accept stable switch positions, maintained contacts and qualified button events. Generate panel requests to the real CCU and arbiter, and latch displayed values and status from their documented sources. Never perform a panel store by writing a private RAM copy. |
| KiCad adapter | Translate physical contacts into the same logical interface and drive the lamps. Board scan timing and pin numbers stay here. Feed the same operator script into the ALD model and into a simulated scan matrix around RTL. |

Start a versioned panel matrix with one row per contact position and lamp.
Record legend, drawing terminal, polarity, NO/NC pairing, KiCad reference and
pin, select code or latch/bit, sample window, permitted states, action,
release behavior and test ID. Check against the original harness and an
exported KiCad netlist before generating constraints. The hierarchy labels
alone do not establish FPGA pin connectivity.

* [buttons.kicad_sch](../kicad/IBM3705VHDL/buttons.kicad_sch) uses twelve
  151 multiplexers, BUTTON_SEL0–3, high/low NO/NC returns, nibble lines,
  diagnostic, mode and display returns. Capture five hex digits coherently.
  Allow settling after changing selection, synchronize returns, qualify a
  stable full scan and test bounce, held keys, ambiguous contacts and rotor
  transitions. Preserve contact order where IBM uses both sides of a key.
* [lampdriver.kicad_sch](../kicad/IBM3705VHDL/lampdriver.kicad_sch) has
  seven 74HC574 latches and ULN2803A drivers. Maintain a coherent 56-bit
  physical image, including spare outputs. Set LAMP_D0–7 before each
  LAMP1_CLK–LAMP7_CLK strobe and observe setup and hold. Verify the latch
  image with a simulated receiver. Preserve the IBM source and latch time
  separately from optional visual persistence. Do not lose brief indicators.
* Keep actual standby power and rail sequencing separate from simulated
  power-good and reset. Check driver defaults, lamp supply selection,
  loads, pin directions and the root sheet before hardware enable. Begin
  with disconnected loads and a walking-lamp harness test.

### Operator acceptance scripts

Use [MLM I](../requirements/SY27-0107-6_3705_MLM_Vol_1_May1979.pdf)
PDF pages 18–25, 66–75 and the individual maintenance procedures. For each
test compare operator-visible results, memory side effects and elapsed IBM
cycles. Test both allowed and inhibited actions and repeat after warm LOAD.

| Script | Required observations |
|---|---|
| Power, panel active, channel enable/select, reset, LOAD | Interlocks, initial indicators, switch-dependent path, countdown, IPL phases and restart. Include invalid channel combinations. |
| Process, STOP, START, instruction step, clock step | Stop boundary, exact progress per press and release, PC, TAR, OP, level, pending service and displayed state. Keep panel refresh alive during stop. |
| Set address/display, register and storage display/store | All five data switches, level/group selection, address increment or retention, byte order, parity, CS1/CS2 sequence and unchanged neighbors. |
| Compare load, compare stop, compare interrupt, manual interrupt | Match and nonmatch, fetch versus operand, priority interaction, resume and clear conditions. |
| Status, display A/B, TAR/OP, lamp test | Every wired lamp individually, display multiplexing, wait/test/load/check/hard-stop states, restoration after lamp test. |
| Diagnostic rotor, scan, patterns, bypass and check reset | Single-address and continuous cases, injected parity faults, first-fault retention and recovery. Test destructive modes on disposable images. |

**Exit test** — `check-ald-panel` and `check-panel-kicad`. Every fitted
control position and lamp has a passing positive and negative test or a
documented hardware-only check. Publish the matrix and outstanding gaps.

## 9D. Derive Type 2 scanner RTL from the drawings

1. Build a standalone scanner reference using Volume IIa pages 106–116.
   Connect CX011 phases and clock checks, CX005–007 count, substitution
   and modulus, CX008 priority registers, CX001–004 requests and ownership,
   CX009 pre-BAR/BAR and CX010 line address/parity. Include AA/AB, CQ and
   level 2 interfaces where the margins lead. Audit ties and polarity.
2. Make a source inventory before claiming full scanner coverage. CX covers
   the CCU-facing selection and priority logic. Locate matching Type 2
   scanner and line-interface drawings for ICW, serializers, clocks and
   protocol states beyond those sheets. Translate missing drawings and
   test the gates separately. Where unavailable, mark the reference as
   manual-derived using [MLM II](../requirements/SY27-0107-6_3705_MLM_Vol_2_May1979.pdf)
   pages 99–120, 140, 150–160 and 180. Keep Type 3 evidence separate.
3. For each function record drawing pins, phase, equation or transition,
   RTL state and vector. Compare all C0–C7 transitions, BAR/pre-BAR,
   substitution, wrap, priority and owner before replacing the current
   cursor. Derive service order and scan limits from these traces.
4. Connect ICW reads and stores, including the complete implemented IN/OUT
   register map, service/acknowledge, pending requests, entry to level 2
   and release. Separate IBM fields from internal bookkeeping such as
   the current extra waiting bit. Test all 64 entries, disabled positions,
   simultaneous bit service and OUT, delayed IN, overwrite, starvation
   and lost service. Record exact request-to-service latency by phase.
5. Extend [scanner.v](../rtl/scanner.v), [sdlc_line.v](../rtl/sdlc_line.v)
   and [bsc_line.v](../rtl/bsc_line.v) in small compared changes. Cover
   sync hunt, PDF/SDF and PCF transitions, flags, stuffing, abort, raw
   mode, BSC synchronization and transparent traffic, CRC, parity,
   underrun/overrun and recovery. Trace CR001–008 for CCU CRC behavior.
   Retain the [BSC regressions](type2-bsc.md). Add start-stop and NRZI
   with the selected line-set evidence. Keep unsupported modes explicit.

**Exit test** — `check-ald-scanner` compares scan and service traces with
one and multiple pending lines. `check-ald-lines` compares each emitted bit,
sampled character, status and interrupt. Distinguish drawing-backed tests
from manual vectors and software interoperability.

## 9E. Internal line timing without a modem

Keep IBM-visible Set Mode, New Sync, clock selection and modem control.
Replace the source of bit timing at the line boundary. Start alongside 9D.

* Use one system clock with per-line fractional accumulators producing
  one-clock TX and RX enables. Derive the increment by rounding
  `2^width × tick_rate / system_clock`. Use the actual oscillator frequency.
  For synchronous test peers provide a forwarded clock if the wiring and
  peer support it. For independent incoming clocks use a qualified return
  clock or a validated receive phase recovery scheme. Two free-running
  clocks at the same nominal baud can drift. For start-stop use oversampling
  and re-center on each start bit.
* Generate independent clock and control state per connector. Map logical
  lines to physical ports by configuration. Separate DTR/RTS from simulated
  DSR, CTS and carrier. Provide direct-link, loopback and scripted delay,
  drop and clock-loss profiles. Verify idle mark, turn-around, loss during
  a character, Set Mode changes, New Sync and restart. Avoid permanently
  forcing all modem inputs high.
* [serialports.kicad_sch](../kicad/IBM3705VHDL/serialports.kicad_sch)
  exposes four sets of TXD/RXD, RTS/CTS, DSR, RI and TXCLK/RXCLK labels.
  The root sheet labels TXCLK into the serial sheet and RXCLK out. Resolve
  DCD and DTR mapping, jumpers and direction at the connector before
  assigning pins. Do not silently use RI for carrier.
* Current 023 bit visits take priority and 020 waits for rotation.
  Latch events per line, prove worst-case service capacity under coincident
  strobes and CPU writes, and expose any overrun through the documented
  status. Keep clocks running independently of CPU stalls. Verify the IBM
  inhibit rules for scanner stop. Do not pause a peer's line clock to hide
  missed service.

**Exit test** — `check-line-clock` measures average frequency error,
minimum/maximum interval, sampling phase, long-run drift and loss/recovery
at each selected rate. A fractional divider should use adjacent integer
intervals. Test 1, 2 and 4 lines with equal and different rates and phase
offsets. Include a shared-clock synchronous peer and an independently
timed peer for supported receive modes.

## 9F. Integration and release evidence

Run staged builds on the actual XC6SLX16 target after the phase scheduler,
panel, one line and four lines. Compare LUTs, occupied slices, RAM, I/O,
clock resources and routed timing against a fresh baseline. Include SRAM,
panel and serial constraints. Historical [estimates](resource-usage.md)
cannot establish headroom for the new design. Repeat saved channel and NCP
exchanges under panel operations and simultaneous line traffic. Require
no unexplained differences, dropped events or missed deadlines. Test a
real peer and harness before claiming hardware equivalence.

Start with 9A and the panel matrix. Build the CX reference and line clock
bench concurrently. Integrate panel and scanner requests only once 9B
defines their shared arbitration. Keep paired traces and a coverage report
for every release with separate results for instruction semantics, machine
cycles, phase timing, panel, scanner and physical I/O.
