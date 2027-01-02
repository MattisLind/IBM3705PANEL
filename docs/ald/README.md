# 3705-II Volumes II, IIa and III ALD netlists

The filenames follow the drawing numbers. Numbered ports such as `w102`
are local to a single sheet. Use the margin references to connect
different sheets.

## Phase 8 — native panel LOAD through record execution

Run `make check-ald-native-ipl` for cold and warm LOADs with immediate
and delayed host service, followed by a passive R5 comparison.
`make wave-ald-native-ipl` runs the immediate case and writes
`build/ald/native-ipl.vcd`. Both targets produce these traces.

* `build/ald/native-ipl.csv` records run, fetch number, simulation ns,
  hexadecimal byte PC and opcode at settled I1.B.T3. Each run ends after
  two confirmations of the terminal branch. Rows describe fetches, so the
  OUT at 00164 is fetch 464 even though 463 instructions precede it.
* `build/ald/native-io.csv` records run, ns, PC, write flag, hexadecimal
  port and value at the T0 interface. Local-store IN/OUT stays inside the CCU.

The [bench](../../sim/ald_native_ipl_tb.v) drives power and clock inputs,
presses LOAD and presents the same CA2 command 05 and 14-byte record as
the hybrid test. It never writes PC, TAR, instructions, memory or registers.
The target compiles neither `rtl/ccu.v` nor the hybrid IPL wrapper. If
`build/ros.hex` is missing, Make runs `make reference` to obtain the
256-word R5 maxiROS image.

| Checkpoint | Observed action |
| --- | --- |
| LOAD | AP007, CU010 and CP007 sequence reset. CU007 and CP001 grant maintenance steals. |
| CS1 | TAR advances one byte through the ALU. CW001 selects SAR[8:1] and SAR[0]. CU012 and CS005 merge the byte. The bench checks 512 frame writes, parity and the full RAM image. |
| Level 1 | SAR[9] triggers loaded. CP005, CP002 and CP003 select the first vector. At 00010 the CCU executes ST 0082. CL005 preserves the interrupted R0 and CS004 forces 00012 at I3.D. |
| maxiROS | Local-store and storage tests lead to OUT 57 at 00164. CA2 accepts the host command. The CCU observes its interrupt and programs INCWAR via OUT 50. |
| Transfer | CA2 reads 8FF8 and 0400 at 001FA and 001FC. The bench checks each byte address, lane and value from 00400 through 0040D. |
| Handoff | OUT 77 clears IPL2. The CCU branches via the record entry at 001EE to 00404, executes 11C8, 800C, 5144 and 5774, and loops on A803 at 0040C. The host receives status 0C. |
| Restart | A second LOAD without power reset retains the previous payload, repeats the full copy and transfer and reaches the same branch. |

### Passive R5 comparison

The [comparator](../../scripts/ald/compare_ipl.py) runs after both
simulations. Make generates missing `build/steps` and `build/event`
with `make reference`. The latter trace includes the 479 rows of
`steps` and six more instructions. The R5 [hook](../../sim/hooks.h)
injects an interrupt after two complete polls at 00168–00174.

| Host timing | Fetches per LOAD | R5 PC/opcode matches | External port transfers checked |
| --- | ---: | ---: | ---: |
| Immediate command and continuous data | 541 | 471 | 19 |
| Delayed command and spaced data | 573 | 485 | 25 |

The immediate case sees 00008 at IN 77 on the first poll. Its first
471 PC/opcode pairs match the start of `steps`. At fetch 472 the CCU
reaches 00176 while R5 loops at 00174. To compare the successful poll
including its input value, the checker uses event rows 1–465 and 480–485.
The delayed case waits 64 channel ticks (16 μs) from CA2 ready and
inserts 5–11 ticks between record bytes. It matches all 485 event rows in
order. Its CSV names end in `-delayed.csv`.

For both timings, cold and warm runs agree through the terminal branch.
The checker verifies R5's final next PC 00176 and compares external port
addresses, directions and values. R5 provides no further execution
trace here. The DMA and record checks use the bench assertions above.
Only CA2 handshakes and timers govern the host delays.

### Native model boundaries

* [ald_machine](../../sim/ald_machine.v) with `NATIVE_IPL=1` connects
  panel reset internally. Its power-on convention is blank main and
  local storage with odd parity. Local writes are disabled during power
  reset. LOAD never repeats initialization. The ordinary default still
  accepts external reset and preloaded programs.
* [ald_load](load_sheets.v) selects the alternate ROS, channel 1A,
  process mode and level 1. Panel samples are accelerated. Unused
  interrupt bids, console operations and scan modes are inactive.
  The model qualifies bootstrap stores with CS1 because CU010 can
  request a store one cycle before CP001 grants maintenance. It routes
  gated CCU and adapter input through the existing ADBUS connection.
* The [RTL CA2](../../rtl/ca2.v) supplies the external port responses
  including the configured panel values. Host handshakes use the rising
  edge of `channel_clk`. A simulation bridge arbitrates unused T0 slots
  on the same single-port RAM, preserves CPU sense data, and merges byte
  writes with regenerated parity. This tests adapter transactions and
  the CPU polling loop. Native adapter cycle-steal arbitration, I/O
  parity faults and general interrupt dispatch remain unverified.
* The execution wiring audit below covers the default configuration.
  The panel path is exercised by simulation. For the bootstrap data
  flow see IBM MLM 6-961 and 6-964. The ST special case is described
  under Store. Volume II pp. 71, 72 and 98 show the CL004 BM
  complementary outputs, CL005 write inhibit and CS004 vector gating.

## Autonomous execution from persistent RAM

Run `make check-ald-memory` with Icarus Verilog or `make wave-ald-memory`
to record `build/ald/machine.vcd` and `build/ald/machine.csv`. The latter
has one row per accepted transaction. Its sample times include a 1 ns
observation delay after the RAM edge. Filter for cycle 100 and store 0
to see instruction fetches. SAR is a byte address.

The [machine](../../sim/ald_machine.v) connects [ald_execute](execute.v)
directly to [ordinary synchronous RAM](../../rtl/ald_ram.v). Only the
frame controls and a delayed T0 clock reach storage. The
[testbench](../../sim/ald_machine_tb.v) preloads the program and data,
initializes TAR and the first register group and releases its overrides
before A.T0. All subsequent instruction addresses and operations come
from the ALDs. No `rtl/ccu.v` or panel IPL sequence participates.

The program starts at byte address `10000`. It loads `1ABCD` via R4,
stores the low halfword via R2 and swaps its two bytes with character
stores. It loads `CDAB` and stores and reloads the full 18-bit result.
The word at `00104` changes from `9BD1` to `9BD0` as the ALDs clear the
two extension bits. The loop at `1000E` increments R1, stores its low
halfword, overwrites R1 from R2, reloads from RAM and branches back.
After three loops R1 and the word at `00102` contain `CDAE`. The bench
checks 22 instruction fetches, 38 total reads and eight writes, with
RAM sampled both 3 and 55 ns into T0 on separate runs.

Two further runs corrupt a stored instruction or operand parity bit
before execution. CK006 captures `00400` and `10000` respectively and
both produce hard stop. The [RAM unit test](../../sim/ald_ram_tb.v)
checks 128 and 256 KiB address bounds, reset retention, diagnostic parity
and response hold. See the [interface contract](storage-interface.md)
for initialization, timing and installation limits.

## Phase 6 autonomous instruction diagnostics

Run `make check-ald-program` for all thirteen RAM images or select one with
`make check-ald-program ALD_PROGRAMS=link`. The aggregate `make check-ald`
includes these tests. Run `make wave-ald-program` to generate one VCD and
one CSV per image under `build/ald/program-<name>.*`.

The [diagnostic fixture](../../sim/ald_program_tb.v) initializes 256 KiB
RAM and the first register group using the [shared helpers](../../sim/ald_machine_helpers.vh).
It builds the expected cycle and register tables before releasing reset.
The entry PC is `0FFFC`. Only the ALDs drive execution after the one-time
TAR and local store seed. Each image starts a fresh simulation.
An instruction's expected next PC also determines where the fixture
places the next word. An unexpected fetch address therefore fails even
if the wrong address contains the same opcode. The checker observes every
phase, confirms OP and `last_cycle` at D.T3, compares R0–R7 on the last
cycle and checks C and Z on the next A.T0. No ordinary CCU is compiled.

The CSV has one row per machine cycle. Read SAR and data come from the
A-phase call. A store row includes the C-phase data. OP and registers
are sampled at D.T3 and C/Z at the next A.T0. For a multi-cycle instruction,
use its final row for the architectural result. The checker also observes
the next fetch after the final row. Across the thirteen images there are 85
completed instructions, 108 cycles and nine writes.

| Image | Instructions | Cycles | Coverage |
|---|---:|---:|---|
| immediate | 10 | 10 | LRI high and low, ARI, SRI, CRI, XRI, ORI, NRI, TRM |
| register | 10 | 10 | LR, AR, SR, CR, LHR, AHR, SHR, CHR, overflow, borrow and zero |
| logic | 7 | 7 | LR, OR, XR, NR, OHR, XHR, NHR including destination extension retention |
| shift | 4 | 4 | LOR, LHOR, extension and byte boundary shifts, shifted-out bit and zero |
| branch | 8 | 8 | BCL and BZL taken and untaken, backward B, address crossing at `10000` |
| memory | 8 | 19 | LH, IC, STC, L, STH, ST, readback, preserved bits, displacement carries to `20000` and `30000` |
| character | 8 | 8 | LCR, ACR, SCR, CCR, XCR, OCR, NCR, LCOR |
| count | 7 | 7 | BCT loops from three to zero, BB taken and untaken |
| link | 4 | 7 | BAL spanning `0FFFE` and `10000`, BALR return, LA to `21234` |
| counted | 4 | 7 | ICT and STCT with even and odd operands, base updates and unchanged C/Z |
| extension | 6 | 6 | LHR destination X values 0–3, source X, zero halfword and self-transfer |
| return | 4 | 6 | BALR across 64 KiB, return address also used as next opcode, target at `20100` |
| lanes | 5 | 9 | STC from each register byte to both odd and even addresses |

The vectors use GC30-3004-6 chapter 4 (operand rules and instruction
descriptions), the R5 mnemonic table and SY27-0107-6 volume 1 chart 6-240
(BALR takes I1 and I2). Coverage is directed. It does not exhaust operand
values or addressing forms. IN, OUT, EXIT, interrupt entry and cycle-steal
arbitration require external I/O and priority connections beyond this
level-1 top. Existing diagnostic OUT strobe tests and CC timing benches
exercise parts of those paths separately.

### Findings for RTL comparison

* `4580` (LHR R5,R4) transfers `0003` from R4 into R5 initially holding
  `3FFFF`. The ALD result is `30003`. Conversely `2580` loads `0FFFF`
  from R2 holding `3FFFF` when R5 initially holds `00003`. The ALDs
  preserve destination X and ignore source X. The halfword operand rule
  and LHR description in GC30-3004-6 (chapter 4, LHR on 4-11) support
  this interpretation. They do not explicitly prescribe the physical
  X latch state. The R5 emulator clears X. Phase 7B follows the ALDs for
  the hardware model. A physical machine trace is still desirable.
* The [margin inventory](execute-margins.csv) records the X.7 shift feed
  from DR992 to CF004, both shift parity inputs on DP994/DR994 and the
  negative Z parity exits on DG976/DK976 used by CZ002 and DP992/DR992.
  The previous low-byte bit 7 connection to CF004 corrupted LOR, and the
  positive parity calculation at CZ002 inverted IC carry.
* Two modeling choices still need independent electrical confirmation.
  CF003 wire 365 is treated as high. Driving it low masked the extension
  during I2.CD for BAL and LA. CZ003 AH uses set priority on its inverted
  S exit with reset tied up by CZ004. The generic simultaneous set/reset
  model previously returned X for XCR, OCR and NCR. This adjustment is
  local to AH.

## Phase 7 differential comparison

Run from the root with Icarus and Python 3. The production CCU loads
`build/ros.hex` at elaboration. Make invokes `reference` if it is missing.
The diagnostic uses preload mode and skips the ROS copy.

| Command | Result |
|---|---|
| `make check-ald-compare` | Compare both models. Fail on any difference. |
| `make check-ald-compare-strict` | Explicit strict mode, equivalent to the default. |
| `make check-ald-compare-stalls` | Repeat with one wait clock per RTL transfer. Check request stability and cycle completion. |
| `make wave-ald-compare ALD_PROGRAMS=link` | Generate both waveforms for one image. Omit the selection for all thirteen. |
| `make test-ald-compare` | Inject changes into copies of traces to test fault detection and realignment. |

Inspect `build/ald/compare/report.txt` for the first divergence in each image
and the complete list. `differences.csv` records instruction numbers (one-based),
PC, opcode, field and both values. Each program has `.initial`, `.ald.csv`
and `.rtl.csv` files in that directory. Wave mode adds `.ald.vcd` and
`.rtl.vcd`. Run `python3 scripts/ald/compare.py --strict register` to recheck
saved traces for one image.

### How the models are aligned

1. The [ALD program fixture](../../sim/ald_program_tb.v) exports an instruction
   count, R0–R7 and sparse word-address/data pairs before releasing reset. The
   count limits runtime. No expected instruction or cycle sequence reaches RTL.
   Comparison mode seeds the two ALD level-1 flags to zero to match RTL LOAD.
   The ALD runs with its normal Phase 6 assertions, including frame parity.
2. The [RTL fixture](../../sim/rtl_program_tb.v) starts an independent simulation
   of [ccu.v](../../rtl/ccu.v) with its own 256 KiB RAM. It seeds group zero
   after LOAD. IRQ, timer and I/O inputs are inactive. RAM acknowledges each
   request on the first rising edge by default. In the stall run, RAM waits
   one clock per request. RTL has no storage parity interface.
3. The [comparator](../../scripts/ald/compare.py) groups rows by observed
   retirement. ALD `last_cycle` at D.T3 marks the end, with C/Z sampled at the
   following A.T0. RTL samples `machine_cycle` before the edge and `cycle_end`,
   `retire` and registers after nonblocking assignments. I1/I2/I3 map from
   ALD 100/010/001 to RTL 3/4/5. Compare PC, OP, final R0–R7 and C/Z per
   instruction, with OP, word address, pre-access and resulting data and bus
   activity on each cycle. Align SAR down to a word for RTL's address pins.
   The raw SAR, byte enables and RTL write data remain in the traces.

### Phase 7B results and timing

All 13 images agree on 85 retirements, 108 machine cycles, 108 reads and
nine whole-word writes. Default and stalled runs use the same zero-difference
criterion. The old list of allowed differences has been removed. The stalled
run writes `.stall.csv`, `stall-report.txt` and `stall-differences.csv` in
the same output directory as the normal comparison.

* LHR updates the low 16 bits and leaves destination X unchanged. At
  PC `10004`, `4580` now leaves `30003` in R5.
* BALR takes I1/I2 per MLM 6-240. In the link image, `2540` at `10020`
  reads `DEAD` at `10022` in I2 without loading it into OP or the LH CRC
  seed. The link register receives `10022` and R0 receives `10002`.
* STC, STCT, STH and each half of ST now read before writing both lanes.
  A character store merges the selected register byte with the other RAM
  byte. ST replaces the low word at EA+2 in I2, then replaces only the two
  least significant bits of the word at EA in I3. Each pair of transfers
  occupies one machine cycle. LOAD and adapter byte writes are unchanged.

Each ALD cycle lasts 1 µs. The trace records all 16 settled T samples in
`read_phases` and `write_phases` with A.T0 at bit 15. The comparator
maps an accepted RTL read on rising edge 1 to an A call (`f000`) and a
write on edge 2 to a C call (`00f0`). With one wait per transfer the
corresponding edges are 2 and 4. The trace includes the actual edge
numbers, wait count and total clocks. These tests enforce ordering and
pulse windows at the interface abstraction. The RTL uses a synchronous
handshake with a 10 ns test clock and has no physical T phases. Absolute
gate delays, arbitration under DMA contention and untested instructions
remain outside this comparison.

## Execution wiring and storage boundary

Read the [storage interface specification](storage-interface.md) before
connecting RAM. Run `make check-ald-execute-wiring` for the execution
audit, or `make check-ald-phase45` for the combined readiness checks.
The execution audit uses the same tools and CSV format as the hybrid
backplane audit below, with separate baselines.

* [execute-connections.csv](execute-connections.csv) covers the default
  `ald_execute`. The checker traces 2,430 destination bits across 127
  numbered sheets, top ports and the simulation sampler. There are 67
  verified routes, 2,014 provisional contributions, 382 tied bits and
  309 unused sources. Multiple contributions can feed a single bit.
* [execute-margins.csv](execute-margins.csv) records the verified drawing
  routes. Independent checks protect the mapping of AM001 and AM002 pins
  to the external ports, including conversion of sense and store polarity.
  [storage-connections.csv](storage-connections.csv) selects all 328 rows
  touching CM001/003, DB101, AM001/002, DP993, DR993 or DS001–005.
* The `ENABLE_OUT78=1` run adds CK001 and CK002. Apply the
  [removed rows](execute-diagnostic-removed.csv) and
  [added rows](execute-diagnostic-added.csv) to the default inventory
  to obtain diagnostic wiring. Normal execution ties the injection pins
  inactive and leaves `out78_n` unused.
* [ald_check_sampler](storage_checks.v) is an explicit simulation state
  boundary. Its input and output pins have no IBM PDF reference. The
  checker treats this block and numbered sheets as opaque and rejects
  duplicate instances. This guards the single shared register bank.
  The parity and execution tests cover behavior inside those boundaries.

Inspect candidate CSV files under `build/ald/` against the corresponding
files in `docs/ald/` before `make update-ald-execute-wiring`. The update
also enforces structural, frame pin and verified margin checks.
`build/ald/execute-uninstantiated.txt` lists the drawings outside normal
execution. Remaining provisional routes require drawing review. Ties
include the fixed level, FET frame selection, disabled panel/adapter
paths and inactive maintenance inputs described in the execution notes.

## Backplane connection inventory

Run `make check-ald-wiring` from the repository root with Python 3 and
Verilator supporting `--json-only` (tested with 5.054). This is also part
of `make check-ald`. The [checker](../../scripts/ald/check_connections.py)
elaborates [ald_backplane](backplane.v), follows wrapper assignments and
port connections bit by bit, and compares the resulting wiring with
[connections.csv](connections.csv). Connections stop at numbered sheet
ports and the top-level interface. Sheet internals and the external RTL
bridge are outside this check.

Each row names a source and destination instance, sheet, pin and PDF volume
and page. `signal_path` lists intermediate Verilog aliases in source order.
`transfer` records wiring operations in the same order. For example, each
input bit of a parity calculation contributes a row with `REDXOR > NOT`.
An empty path means no intermediate aliases. `direct` preserves the
electrical level even when the signal is active low.

| Status | Meaning |
|---|---|
| verified | Both drawing margins were checked and the elaborated route agrees with [margins.csv](margins.csv). The original signal and its + or - polarity are recorded. |
| provisional | The source and transfer are known from Verilog. IBM polarity and margin agreement await review. |
| tie | A constant drives this input bit. The source pin field holds its value. |
| unused | This source has no consumer within the backplane or at its output ports. |

The inventory has 18 verified panel routes and the verified frame call
(DS001 w305 to AM001 w56), 924 provisional contributions, 453 constant
inputs and 400 unused source bits. For example,
the + LOAD PUSHBUTTON IN signal runs from AP007 wire 467 at EC4 (II p30)
to CU010 wire 8 (II p109). The checker requires this exact direct
connection even during an inventory update. It also rejects missing inputs,
undriven paths, multiple drivers, wiring alias loops and unsupported wrapper
expressions. It cannot establish gate behavior or validate the hand-entered
drawing transcriptions. See `build/ald/uninstantiated.txt` for the numbered
sheet files outside the current hierarchy.

### Reviewing a change

1. Trace both printed margins. Add a row to `margins.csv` for each confirmed
   direct link, using the source exit coordinate and the original polarity.
   Leave ambiguous connections provisional.
2. Run `make check-ald-wiring`. Fix structural errors first. For a changed
   inventory, inspect `diff -u docs/ald/connections.csv build/ald/connections.csv`.
3. After reviewing the diff, run `make update-ald-wiring` to refresh the
   snapshot, then `make check-ald`. Keep the snapshot with the wiring change.

### Simulation ties to revisit

Filter the inventory by `status=tie` to find the exact pin and level.
Some ties select a configuration. Others stand in for missing logic.

| Destination | Current assumption |
|---|---|
| AP003–AP008 | Diagnostic process, process mode, status display, channel 1A, inactive START/STOP, STORE, DISPLAY, CHECK RESET, interrupt and lamp test. LOAD and RESET remain external inputs. |
| AP009, AP010, AP012 | Unmodeled display and indicator inputs fixed for the IPL test. |
| CC001–CC008 | FET storage selected. Display, register selection and local-store write controls are fixed. Two-cycle, level-5 and I/O-check controls need execution logic. |
| CP007, CU001–CU010 | Unused maintenance, check, timer and CPU output controls are fixed, including OUT 77/79. |
| CU012 | Alternate ROS drives the active input path. Other input contributors are zero. |
| AA, AB, AM, DB, DS | Fixed adapter and storage configuration and unmodeled cable inputs. |
| DF–DM | SAR selects ADBUS. Other Y inputs and TAR controls are fixed. |
| DN, DP, DQ, DR | OP fetch path enabled with the other datapath sources held inactive. |
| CA, CD | Missing execution controls held at decoder bench levels. |

## Start the machine in simulation

Run from the repository root with Icarus Verilog installed.

- `make check-ald-ipl` presses LOAD after power-on and again after the test program runs.
- `make wave-ald-ipl` also writes `build/ald/ipl.vcd`. Follow `load_button`,
  `display_b`, `bootstrap`, `req`, `addr`, `retire` and `pc`.
- `make check-ald` runs the sheet benches and both hybrid and native IPL tests. The
  [backplane bench](backplane_tb.v) walks all 18 address bits and all 16
  data bits and checks SAR and OP retention.

If `build/ros.hex` is missing, Make runs `make reference`. This uses Python,
Git and a C compiler and downloads the pinned IBM3705_R5 source on first use.

[ald_backplane](backplane.v) connects 65 of the 228 numbered Verilog sheets.
The panel contacts, CC timing ring, priority and IPL control drive the startup
sequence. [Address wiring](address_sheets.v) carries ADBUS through SAR to the
storage frame. CW001 and CU012 supply the bootstrap bytes. The
[storage interface](storage_sheets.v) carries writes and sense data, and
the OP latches feed the [opcode decoder](opcode_sheets.v).

[ald_ipl](../../sim/ald_ipl.v) combines those sheets with the existing RTL
CCU and channel. The RTL still sequences memory cycles, generates copy
addresses and byte enables, and executes instructions. The bridge maps the
copy address to CW001 byte selection and holds the first fetch until IPL 1
clears. Scanner and timer activity are disabled. The panel is fixed in
process mode with status selected, and unused maintenance inputs are tied off.

The [testbench](../../sim/ald_ipl_tb.v) supplies 128 KiB of RAM, an 8 MHz
clock, a test reset pulse and accelerated panel samples. The backplane seeds
the CC001 ring at zero for simulation. Each pass checks the three phase
indications, all 512 maxiROS bytes, entry at `0x0010`, and a 14-byte channel
transfer with status `0C`. It finishes after the loaded branch at `0x040C`
retires. Full NCP startup, physical panel timing and standalone ALD execution
remain unverified.

## A sheet inventory

The [E08 index](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_AA_CV_Vol2.pdf#page=1)
lists 35 A drawings. The two sheets of AB010 share one module.
Scan links use one-based PDF pages. The table includes common-model
drawings as well as those marked 3705-II only.

| Verilog | Scan | Function |
|---|---|---|
| [AA001](aa001.v) | [4](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_AA_CV_Vol2.pdf#page=4) | Adapter interface, cables 1 and 2 |
| [AA002](aa002.v) | [5](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_AA_CV_Vol2.pdf#page=5) | Adapter interface, cables 3 and 4 |
| [AA003](aa003.v) | [6](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_AA_CV_Vol2.pdf#page=6) | Adapter interface, cables 5 and 6 |
| [AA004](aa004.v) | [7](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_AA_CV_Vol2.pdf#page=7) | Adapter interface, cables 7 and 8 |
| [AA005](aa005.v) | [8](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_AA_CV_Vol2.pdf#page=8) | Adapter test leads |
| [AB001](ab001.v) | [9](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_AA_CV_Vol2.pdf#page=9) | Cable 1, V4 inbus |
| [AB002](ab002.v) | [10](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_AA_CV_Vol2.pdf#page=10) | Cable 2, U4 outbus |
| [AB003](ab003.v) | [11](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_AA_CV_Vol2.pdf#page=11) | Cable 3, V5 register address and bids |
| [AB004](ab004.v) | [12](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_AA_CV_Vol2.pdf#page=12) | Cable 4, A4 channel controls and ADBUS X |
| [AB005](ab005.v) | [13](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_AA_CV_Vol2.pdf#page=13) | Cable 5, U5 adapter data |
| [AB006](ab006.v) | [14](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_AA_CV_Vol2.pdf#page=14) | Cable 6, A5 adapter controls |
| [AB007](ab007.v) | [15](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_AA_CV_Vol2.pdf#page=15) | Cable 7, A2 line address and priority |
| [AB008](ab008.v) | [16](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_AA_CV_Vol2.pdf#page=16) | Cable 8, A3 identification, requests and common bits |
| [AB009](ab009.v) | [17](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_AA_CV_Vol2.pdf#page=17) | Cable 9, Mod II remote Y3 to Y2 |
| [AB010](ab010.v) | [18–19](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_AA_CV_Vol2.pdf#page=18) | Physical cable paths by board and frame |
| [AJ001](aj001.v) | [20](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_AA_CV_Vol2.pdf#page=20) | Board jumper links, closed when the corresponding control is high |
| [AJ002](aj002.v) | [21](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_AA_CV_Vol2.pdf#page=21) | Memory size installed jumpers, B4E2 |
| [AM001](am001.v) | [22](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_AA_CV_Vol2.pdf#page=22) | Frame 1 FET memory interface, including unused exits |
| [AM002](am002.v) | [23](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_AA_CV_Vol2.pdf#page=23) | Frame 1 FET memory interface, cables 32 and 33 |
| [AP001](ap001.v) | [24](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_AA_CV_Vol2.pdf#page=24) | Panel data switches A, B and C |
| [AP002](ap002.v) | [25](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_AA_CV_Vol2.pdf#page=25) | Panel data switches D and E |
| [AP003](ap003.v) | [26](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_AA_CV_Vol2.pdf#page=26) | Diagnostic control rotor, active-low positions |
| [AP004](ap004.v) | [27](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_AA_CV_Vol2.pdf#page=27) | Mode select rotor, active-high positions |
| [AP005](ap005.v) | [28](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_AA_CV_Vol2.pdf#page=28) | Function select rotor and gated input bits |
| [AP006](ap006.v) | [29](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_AA_CV_Vol2.pdf#page=29) | Push buttons |
| [AP007](ap007.v) | [30](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_AA_CV_Vol2.pdf#page=30) | Channel toggles and push buttons |
| [AP008](ap008.v) | [31](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_AA_CV_Vol2.pdf#page=31) | Power system interface, compare and lamp test |
| [AP009](ap009.v) | [32](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_AA_CV_Vol2.pdf#page=32) | Load, panel and channel indicators |
| [AP010](ap010.v) | [33](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_AA_CV_Vol2.pdf#page=33) | Program display, stops, wait and test |
| [AP011](ap011.v) | [34](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_AA_CV_Vol2.pdf#page=34) | Display A and B, byte X |
| [AP012](ap012.v) | [35](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_AA_CV_Vol2.pdf#page=35) | Display A and B, byte 0 bits 0 to 3 |
| [AP013](ap013.v) | [36](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_AA_CV_Vol2.pdf#page=36) | Display A and B, byte 0 bits 4 to 7 |
| [AP014](ap014.v) | [37](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_AA_CV_Vol2.pdf#page=37) | Display A and B, byte 1 bits 0 to 3 |
| [AP015](ap015.v) | [38](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_AA_CV_Vol2.pdf#page=38) | Display A and B, byte 1 bits 4 to 7 |
| [AU001](au001.v) | [39](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_AA_CV_Vol2.pdf#page=39) | Unused entries, scope exit and supply connections |

### Reading and testing the A sheets

- AA and AM connect the numbered wires across the entry, exit and feed
  blocks. AA004 fans wire 44 out to 119, 121 and 123. AA005 gives names
  to the three unnumbered test leads. AM001 retains unused exits.
- AB001–AB008 index the pins in printed row order, starting at zero.
  Each element travels in its signal direction. For example, on AB008
  identify lines travel toward the CS and requests return toward the CCU.
  Cascade one stage per installed board. AB003 uses an asserted-level OR
  for D09. Drive `local_decode` low for the dummy-board jumper.
  AB004 and AB006 implement the printed crossings and remote bypass.
  AB004 also has a Type 1 stop option. The special CA-4 cases referred to
  PA054 and PA061 require those drawings. AB007 interprets I as inversion
  and A as AND. AB008 exposes the three local insertions as inputs.
  AB009 applies only with the Mod II remote installed. AB010 reports
  board presence along each cable route, including the repeated third
  expansion frame. It does not simulate terminator impedances.
- AJ001 models the jumper positions as configuration inputs. Use ground
  on wires 2 through 52 in steps of ten. Note 2 applies **at or below**
  64 K. The ROS escape selector chooses the external signal or ground.
  AJ002 allows independent straps. Open links and AU001 unused entries
  drive high impedance. Apply receiver bias explicitly. AU001 wire 411
  follows the ground symbol even though its margin says “+ TIE UP”.
- AP001–AP008 use high for a closed contact or pressed button. Hex
  switches are four-bit values with index 0 most significant. Rotor
  contact indices are the printed T numbers. Drive the appropriate
  contacts together for each detent. The model omits bounce, relay
  delays and voltage conversion. AP008 uses the right-margin number
  332 for phase A sample.
- AP009–AP015 represent the AC phases as active-high enables and the
  OR-ID outputs as low-true sinks with valid supply and ground. Lamp
  outputs are high while lit. Supply both phases separately to observe
  the two displays. AP009 wire 104 feeds AP010 wire 26. AP008 wire 474
  tests AP009–AP011 and wire 481 tests AP012–AP015. These are functional
  interpretations of the indicator circuits. Lamp brightness and
  persistence are outside the model.

Run the [A sheet regression](a_sheets_tb.v) from the repository root.

```sh
iverilog -g2012 -Wall -Wno-timescale -s a_sheets_tb -o /tmp/3705-a-test docs/ald/*.v
vvp /tmp/3705-a-test
```

The test drives each AA001–AA004 and AM001–AM002 source separately.
It also checks AB004 crossings, AB008 shifts, AJ002 straps, AP002 gating
and AP012 phase selection, power and lamp test. The individual sheet
models are references independent of the synthesizable CCU.

## ALU control and instruction decode

| Drawing | Scan | Verilog |
|---|---|---|
| CA001 | [Page 40](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_AA_CV_Vol2.pdf#page=40) | [ca001.v](ca001.v) |
| CA002 | [Page 41](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_AA_CV_Vol2.pdf#page=41) | [ca002.v](ca002.v) |
| CA003 | [Page 42](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_AA_CV_Vol2.pdf#page=42) | [ca003.v](ca003.v) |
| CA004, ALU controls | [Page 43](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_AA_CV_Vol2.pdf#page=43) | [ca004.v](ca004.v) · [notes](ca004.md) |
| CD001 | [Page 52](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_AA_CV_Vol2.pdf#page=52) | [cd001.v](cd001.v) |
| CD002 | [Page 53](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_AA_CV_Vol2.pdf#page=53) | [cd002.v](cd002.v) |
| CD003, cycle and instruction decode | [Page 54](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_AA_CV_Vol2.pdf#page=54) | [cd003.v](cd003.v) |
| CD004 | [Page 55](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_AA_CV_Vol2.pdf#page=55) | [cd004.v](cd004.v) |

[alu_decode_sheets.v](alu_decode_sheets.v) joins CA001–CA004 and CD001–CD004 by
their margin references and exposes each sheet's external outputs for
probing. Its inputs are the wires driven from elsewhere in the CCU,
including opcode-register polarities, timing signals, and mode lines.
CA004 shares the CC006AF2 T0 signal with CA003 wire 22. Its byte X
OR control includes one inferred input on AG, documented in the
[CA004 notes](ca004.md).

## Logic model

- A wedge is represented by the corresponding input or output
  polarity. DCD outputs compare the asserted input bits using the
  printed weights. The unused DCD input feed called out by AU001 is
  exposed as a port on each sheet that uses it. The simulation fixture
  drives it low to select the decoder outputs numbered 8–15.
- The equations model the visible A, OR, AR, N, OE and DOT sections
  at Boolean level. Compound blocks are expressed in the order of
  their drawn groups. OR DOT is modeled as an asserted-level OR.
  Electrical loading, driver resolution and propagation delays
  are outside this model. CD001 block BF shows wire 279 at the gate
  and 278 at the margin. The model exposes the margin number 278.
- [ald_polarity_hold.v](ald_polarity_hold.v) models the PH blocks as
  transparent while their printed control is asserted. They hold the
  last value when it drops. Outputs begin unknown until their first
  control interval. This is a functional interpretation of the
  [IBM maintenance legend](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/SY27-0107-6_3705_MLM_Vol_2_May1979.pdf#page=5).
  The waveform and ordering of the original CCU clocks still need
  checking against the CC timing sheets.

## Reproduce the checks

From the repository root:

```sh
iverilog -g2012 -Wall -s ca004_tb -o /tmp/3705-ca004 docs/ald/ca004*.v docs/ald/ald_polarity_hold.v
vvp /tmp/3705-ca004
iverilog -g2012 -Wall -Wno-timescale -s alu_decode_sheets_tb -o /tmp/3705-ald-check docs/ald/*.v
vvp /tmp/3705-ald-check
verilator --lint-only -Wno-LATCH --top-module alu_decode_sheets docs/ald/alu_decode_sheets.v docs/ald/c[ad]00[1-4].v docs/ald/ald_*.v
```

The standalone CA004 test sweeps all 16,384 data combinations with
T0 asserted and checks retention while the inputs change outside T0.
The connected test drives all 65,536 opcode words for the B, BCL, BZL,
BCT, BALR, and EXIT checks. It also checks representative IN and
OUT instructions through CD003/CD004, all eight CA003 BB decode
outputs, CA003 XOR tracking and retention, and CA004 byte X and
complement controls across the XRI to ORI transition. These checks cover selected decoded outputs and a
functional latch model. They leave the other equations and
hardware timing to be verified before using the diagrams to
change production RTL.

## CC, CF, CG, CK, and CL sheet inventory

The E08 index in [Volume II](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_AA_CV_Vol2.pdf#page=2)
lists 25 sheets in these groups. PDF page numbers below are one-based.

| Group | Drawings | PDF pages | Transcribed modules |
|---|---|---|---|
| CC | CC001–CC008 | 44–51 | [CC timing sheets](#cc-timing-reference) |
| CF | CF001–CF004 | 56–59 | [CF001](cf001.v), [CF002](cf002.v), [CF003](cf003.v), [CF004](cf004.v) |
| CG | CG001 | 60 | [CG001](cg001.v) |
| CK | CK001–CK007 | 61–67 | [CK001](ck001.v), [CK002](ck002.v), [CK003](ck003.v), [CK004](ck004.v), [CK005](ck005.v), [CK006](ck006.v), [CK007](ck007.v) |
| CL | CL001–CL005 | 68–72 | [CL001](cl001.v), [CL002](cl002.v), [CL003](cl003.v), [CL004](cl004.v), [CL005](cl005.v) |

Together with the CA and CD drawings above, these groups cover all
33 indexed drawings on PDF pages 40–72 with the prefixes CA, CC, CD,
CF, CG, CK and CL.

### CF, CG, CK and CL reference

| Drawing | Scan | Function |
|---|---|---|
| CF001 | [Page 56](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_AA_CV_Vol2.pdf#page=56) | Force constants |
| CF002 | [Page 57](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_AA_CV_Vol2.pdf#page=57) | Constant decoder and A-bus bits |
| CF003 | [Page 58](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_AA_CV_Vol2.pdf#page=58) | SDR to A-bus gates and parity |
| CF004 | [Page 59](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_AA_CV_Vol2.pdf#page=59) | Constant byte selection, address constants and shifts |
| CG001 | [Page 60](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_AA_CV_Vol2.pdf#page=60) | Hex switch and indata gates |
| CK001 | [Page 61](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_AA_CV_Vol2.pdf#page=61) | Output 78 error injection and firing sequence |
| CK002 | [Page 62](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_AA_CV_Vol2.pdf#page=62) | Output 78 injection mask |
| CK003 | [Page 63](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_AA_CV_Vol2.pdf#page=63) | Parity checks and ALU or B-register errors |
| CK004 | [Page 64](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_AA_CV_Vol2.pdf#page=64) | Error reporting gates |
| CK005 | [Page 65](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_AA_CV_Vol2.pdf#page=65) | Error reporting gates |
| CK006 | [Page 66](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_AA_CV_Vol2.pdf#page=66) | Machine check capture and error groups |
| CK007 | [Page 67](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_AA_CV_Vol2.pdf#page=67) | Program level 1 and machine check requests |
| CL001 | [Page 68](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_AA_CV_Vol2.pdf#page=68) | Local store R1 preselection |
| CL002 | [Page 69](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_AA_CV_Vol2.pdf#page=69) | Local store register selection |
| CL003 | [Page 70](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_AA_CV_Vol2.pdf#page=70) | Local store R2 preselection and RR write conditions |
| CL004 | [Page 71](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_AA_CV_Vol2.pdf#page=71) | Local store E2 and zone selection |
| CL005 | [Page 72](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_AA_CV_Vol2.pdf#page=72) | Branch conditions and conditional local store write |

- CF002 BC uses the printed decoder weights 8, 4, 2 and 1. CF004 AC
  selects a byte. CF003 models the −0.75 V feed on wire 365 as high for BAL and LA.
  CG001 exposes floating inputs for the board configuration.
- CK001 retains the ready and remember latch feedback. CK003 treats
  the N marks on the wire 109 controls and the wire 17 gates as
  negative inputs. Wire 5 sets the three PH stages. CK006 feeds the
  positive machine check signal 204 back to inhibit further sets.
  Release the error inputs before applying reset on wire 72. Concurrent
  set and reset have unknown results in the FL model.
- CL005 note 1 identifies AC as a polarity hold. It samples the
  low-true zero indication on wire 58 while T1 is high and retains
  it for the branch decision. The model omits feedback gate delays.

The [CF, CK and CL testbench](cf_ck_cl_tb.v) connects CF002 to CF004
and CL001 and CL003 to CL002. It checks generated bits, SDR blocking,
output 78 firing, parity capture, machine check requests, all 17 CK006
fault sources, register selection and conditional writes. These checks
exercise selected paths. The voltage and control interpretations and
the timing of the feedback paths still need hardware verification.

```sh
iverilog -g2012 -Wall -s cf_ck_cl_tb -o /tmp/3705-cf-ck-cl docs/ald/ald_*.v docs/ald/c[fkl]*.v
vvp /tmp/3705-cf-ck-cl
```

Verilator flags the intentional latch feedback in CK001 and CK006
as `UNOPTFLAT`. To lint these independent reference modules together,
allow multiple tops, latches and those feedback paths.

```sh
verilator --lint-only -Wno-MULTITOP -Wno-LATCH -Wno-UNOPTFLAT docs/ald/ald_*.v \
  docs/ald/cf00[234].v docs/ald/ck00[1367].v docs/ald/cl00[1235].v
```

## CC timing reference

| Drawing | Function | Module |
|---|---|---|
| CC001 | ABCD phase counter | [cc001.v](cc001.v) |
| CC002 | Instruction and cycle-steal phase gates | [cc002.v](cc002.v) |
| CC003 | Instruction and cycle-steal phase gates and card option | [cc003.v](cc003.v) |
| CC004 | Instruction and cycle-steal cycle counter | [cc004.v](cc004.v) |
| CC005 | CS2, clock check and cycle-counter check | [cc005.v](cc005.v) |
| CC006 | Local-store address and T-phase decoding | [cc006.v](cc006.v) |
| CC007 | Clock, clock step and storage call timing | [cc007.v](cc007.v) |
| CC008 | Instruction start, cycle steal and stop | [cc008.v](cc008.v) |

[cc_timing_sheets.v](cc_timing_sheets.v) joins the eight sheets by margin
reference. Supply the 8 MHz oscillator waveform and the external decode,
panel, priority, and storage control signals at the wrapper inputs.
Probe `ccNNN_wNNN` outputs using the wire numbers in [Volume II, pages
44–51](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_AA_CV_Vol2.pdf#page=44).
The CC003 THRU connection defaults to the bottom input (PN 5857421).
Set `CS2_FROM_GO=1` for the top input (PN 8239339).

PH blocks use the shared functional latch model. FL blocks use
active-high set and reset after the drawn input gating. CC007 NT inputs
are modeled as falling-edge toggles. The +125 ns signals are generated
by the drawn second PH stage at A.T2. Their delay follows the supplied
clock phases. Gate propagation and card loading are idealized.

Run `make check-ald-clock` from the repository root. The connected bench
samples 56 machine cycles at 16 points each, one ns after each edge of
the 8 MHz oscillator. Each ABCD interval spans four 62.5 ns T phases.
One complete machine cycle takes 1 microsecond. The bench checks the
125 ns delayed cycle outputs at A.T2, instruction and steal gates, and
the absence of CC005 clock and counter errors. CC006 must hold the local
store address sampled at T0 through T3 and assert enabled writes at T3.

External stimuli select repeated I1, I1/I2 and I1/I2/I3 sequences, program
and hard stop followed by release, repeated CS1 and alternating CS1/CS2.
Stop checks require idle machine cycles while the phase ring keeps running.
CC004 AF and CC005 AE, AH and AD use the polarities traced on pages 47–48.
An exploratory CS1 → I1 → steal test returned CS1 again with panel store
asserted. Confirm the intended arbitration and remember-CS1 behavior on
the drawings before relying on interrupted steals.

`make wave-ald-clock` writes `build/ald/clock.vcd` and settled samples in
`build/ald/clock.csv`. See [storage timing](#storage-call-and-m-bus-timing)
for the call pulse checks. Clock step and hardware power-up remain unverified.
The fixture
seeds CC001 to zero and primes the counters for two revolutions. Card test
reset alone leaves the ring unknown in four-state simulation.
CC001's two B-time outputs follow the negative polarity printed in
the right margin. CC008's program-stop input is modeled as an
active-low inhibit on fresh instruction starts.

```sh
iverilog -g2012 -Wall -Wno-timescale -s cc_timing_sheets_tb \
  -o /tmp/3705-cc-test docs/ald/*.v
vvp /tmp/3705-cc-test
```

## CM through CZ sheet inventory

The 49 drawings on Volume II pages 73–121 complete the 82 C drawings
in that volume. Volume IIa adds 19 circuit drawings. Its CW000 index
and pages 8–105 contain bootstrap documentation, flowcharts, listings,
and installation material. The CW modules implement the ROS hardware
interface. The listings have not been transcribed into ROM images.

### Volume II

| Drawing | Scan | Function |
|---|---|---|
| [CM001](cm001.v) | [Page 73](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_AA_CV_Vol2.pdf#page=73) | Memory control |
| [CM002](cm002.v) | [Page 74](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_AA_CV_Vol2.pdf#page=74) | Address exception and memory size |
| [CM003](cm003.v) | [Page 75](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_AA_CV_Vol2.pdf#page=75) | Frame select and memory diagnostic register |
| [CP001](cp001.v) | [Page 76](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_AA_CV_Vol2.pdf#page=76) | Cycle steal priority |
| [CP002](cp002.v) | [Page 77](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_AA_CV_Vol2.pdf#page=77) | Program bids, masks and interrupt address |
| [CP003](cp003.v) | [Page 78](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_AA_CV_Vol2.pdf#page=78) | Current and entered program levels |
| [CP004](cp004.v) | [Page 79](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_AA_CV_Vol2.pdf#page=79) | Last program level and display |
| [CP005](cp005.v) | [Page 80](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_AA_CV_Vol2.pdf#page=80) | Bid collection and interrupt inhibit |
| [CP006](cp006.v) | [Page 81](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_AA_CV_Vol2.pdf#page=81) | Usage meter |
| [CP007](cp007.v) | [Page 82](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_AA_CV_Vol2.pdf#page=82) | Interval timer and IPL countdown |
| [CQ001](cq001.v) | [Page 83](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_AA_CV_Vol2.pdf#page=83) | Adapter interface controls |
| [CQ002](cq002.v) | [Page 84](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_AA_CV_Vol2.pdf#page=84) | Cycle steal interlock and error sampling |
| [CQ004](cq004.v) | [Page 85](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_AA_CV_Vol2.pdf#page=85) | I/O register selection 70–77 |
| [CQ005](cq005.v) | [Page 86](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_AA_CV_Vol2.pdf#page=86) | I/O register selection 76–7F |
| [CR001](cr001.v) | [Page 87](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_AA_CV_Vol2.pdf#page=87) | P and Q registers |
| [CR002](cr002.v) | [Page 88](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_AA_CV_Vol2.pdf#page=88) | BSC and R parity network |
| [CR003](cr003.v) | [Page 89](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_AA_CV_Vol2.pdf#page=89) | IPL and SAR parity |
| [CR004](cr004.v) | [Page 90](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_AA_CV_Vol2.pdf#page=90) | Installed options and ROS escape |
| [CR005](cr005.v) | [Page 91](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_AA_CV_Vol2.pdf#page=91) | DLC parity network |
| [CR006](cr006.v) | [Page 92](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_AA_CV_Vol2.pdf#page=92) | CRC to input data byte 0 |
| [CR007](cr007.v) | [Page 93](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_AA_CV_Vol2.pdf#page=93) | CRC to input data byte 1 |
| [CR008](cr008.v) | [Page 94](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_AA_CV_Vol2.pdf#page=94) | Input parity and hex switch bits |
| [CS001](cs001.v) | [Page 95](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_AA_CV_Vol2.pdf#page=95) | Maintenance control and LAR |
| [CS002](cs002.v) | [Page 96](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_AA_CV_Vol2.pdf#page=96) | Address checks and SDR byte conditions |
| [CS003](cs003.v) | [Page 97](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_AA_CV_Vol2.pdf#page=97) | TAR and local store control |
| [CS004](cs004.v) | [Page 98](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_AA_CV_Vol2.pdf#page=98) | Data path selection |
| [CS005](cs005.v) | [Page 99](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_AA_CV_Vol2.pdf#page=99) | M bus byte selection |
| [CS006](cs006.v) | [Page 100](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_AA_CV_Vol2.pdf#page=100) | Cycle timing and compare force |
| [CS007](cs007.v) | [Page 101](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_AA_CV_Vol2.pdf#page=101) | Register strobes |
| [CU001](cu001.v) | [Page 102](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_AA_CV_Vol2.pdf#page=102) | Panel indicators and sample pulses |
| [CU003](cu003.v) | [Page 103](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_AA_CV_Vol2.pdf#page=103) | Start, display and store pushbuttons |
| [CU004](cu004.v) | [Page 104](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_AA_CV_Vol2.pdf#page=104) | Address compare and program stop |
| [CU005](cu005.v) | [Page 105](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_AA_CV_Vol2.pdf#page=105) | Test and check stop modes |
| [CU006](cu006.v) | [Page 106](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_AA_CV_Vol2.pdf#page=106) | Hard stop and machine check |
| [CU007](cu007.v) | [Page 107](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_AA_CV_Vol2.pdf#page=107) | Panel storage tests and scans |
| [CU009](cu009.v) | [Page 108](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_AA_CV_Vol2.pdf#page=108) | Bootstrap ROS selection |
| [CU010](cu010.v) | [Page 109](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_AA_CV_Vol2.pdf#page=109) | Initial program load and reset |
| [CU011](cu011.v) | [Page 110](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_AA_CV_Vol2.pdf#page=110) | CCU input data DOT connections |
| [CU012](cu012.v) | [Page 111](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_AA_CV_Vol2.pdf#page=111) | CCU input data DOT connections |
| [CU013](cu013.v) | [Page 112](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_AA_CV_Vol2.pdf#page=112) | Input data parity and error gates |
| [CU014](cu014.v) | [Page 113](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_AA_CV_Vol2.pdf#page=113) | Interrupts, checks and program bids |
| [CU015](cu015.v) | [Page 114](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_AA_CV_Vol2.pdf#page=114) | Service and program controlled interrupts |
| [CV001](cv001.v) | [Page 115](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_AA_CV_Vol2.pdf#page=115) | SP register, key address and SAR parity |
| [CV011](cv011.v) | [Page 116](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_AA_CV_Vol2.pdf#page=116) | One-hot protection key address |
| [CV021](cv021.v) | [Page 117](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_AA_CV_Vol2.pdf#page=117) | Store key buffers 0 and 1 |
| [CV031](cv031.v) | [Page 118](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_AA_CV_Vol2.pdf#page=118) | Store key buffers 2 and 3 |
| [CV041](cv041.v) | [Page 119](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_AA_CV_Vol2.pdf#page=119) | Protection key buffers |
| [CV051](cv051.v) | [Page 120](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_AA_CV_Vol2.pdf#page=120) | Store and protection key readout |
| [CV061](cv061.v) | [Page 121](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_AA_CV_Vol2.pdf#page=121) | Storage protection and check latch |

### Volume IIa

| Drawing | Scan | Function |
|---|---|---|
| [CW001](cw001.v) | [Page 5](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_CW_CX_CZ_Vol2a.pdf#page=5) | Alternate bootstrap ROS |
| [CW011](cw011.v) | [Page 6](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_CW_CX_CZ_Vol2a.pdf#page=6) | Normal ROS bank selection and DOTs |
| [CW012](cw012.v) | [Page 7](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_CW_CX_CZ_Vol2a.pdf#page=7) | Normal ROS matrix and fourth-bank overlay |
| [CX001](cx001.v) | [Page 106](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_CW_CX_CZ_Vol2a.pdf#page=106) | Scanner BAR control |
| [CX002](cx002.v) | [Page 107](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_CW_CX_CZ_Vol2a.pdf#page=107) | Scanner register occupancy and priority |
| [CX003](cx003.v) | [Page 108](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_CW_CX_CZ_Vol2a.pdf#page=108) | Scanner requests and BAR |
| [CX004](cx004.v) | [Page 109](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_CW_CX_CZ_Vol2a.pdf#page=109) | Scanner priority register selection |
| [CX005](cx005.v) | [Page 110](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_CW_CX_CZ_Vol2a.pdf#page=110) | Scanner counter |
| [CX006](cx006.v) | [Page 111](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_CW_CX_CZ_Vol2a.pdf#page=111) | Substitution control register and modified counter |
| [CX007](cx007.v) | [Page 112](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_CW_CX_CZ_Vol2a.pdf#page=112) | Scanner modulus and priority data |
| [CX008](cx008.v) | [Page 113](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_CW_CX_CZ_Vol2a.pdf#page=113) | Four nine-bit priority registers |
| [CX009](cx009.v) | [Page 114](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_CW_CX_CZ_Vol2a.pdf#page=114) | Pre-BAR, BAR and input data |
| [CX010](cx010.v) | [Page 115](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_CW_CX_CZ_Vol2a.pdf#page=115) | Scanner line address and parity |
| [CX011](cx011.v) | [Page 116](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_CW_CX_CZ_Vol2a.pdf#page=116) | CSB phase generator and clock check |
| [CZ001](cz001.v) | [Page 117](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_CW_CX_CZ_Vol2a.pdf#page=117) | Zero condition |
| [CZ002](cz002.v) | [Page 118](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_CW_CX_CZ_Vol2a.pdf#page=118) | Carry terms and condition write enable |
| [CZ003](cz003.v) | [Page 119](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_CW_CX_CZ_Vol2a.pdf#page=119) | Halfword and byte carry |
| [CZ004](cz004.v) | [Page 120](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_CW_CX_CZ_Vol2a.pdf#page=120) | Zero latches by program level |
| [CZ005](cz005.v) | [Page 121](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_CW_CX_CZ_Vol2a.pdf#page=121) | Carry latches by program level |

### Interpretation and simulation

These are standalone reference modules. The wire numbers restart on
each drawing. Use the source and destination references in the scan
margins when connecting sheets. The production RTL does not instantiate
these modules.

- CM002 treats the two unconnected comparator pairs as equal. CR002
  uses the printed margin input 18 for BA's second term. The number
  beside the gate looks like 19.
- CP006 exposes the AJ test pin as `test_pin`. CP006 and CP007 advance
  their pulse chains together at the selected edge. CX005 models equal
  J/K inputs as toggles on the rising edge of C3. CX003 models the
  grounded ID lead as low and the resistor lead as high.
- CV021 and CV031 use [ald_store_keys.v](ald_store_keys.v). The unlabeled
  weight 16 input is taken as wire 2. Store keys write on the falling
  edge of wire 82. The protection and priority arrays on CV041 and CX008
  use one-hot selects and write on the rising edge of the control input.
  Inactive banks contribute zero to DOT connections. Unwritten entries
  are unknown. Drive CV041's spare selects 37, 44 and 51 low.
- Set `ROM_FILE` on CW001 to a hex file of 256 big-endian 16-bit words.
  CW012 accepts 1,024 logical bytes in bank order, with the fourth-bank
  overlay already combined. Both use `$readmemh`. An empty parameter
  leaves the contents unknown. The tests use synthetic data.
- The model retains feedback gates and uses the existing PH and FL
  conventions. Initial state, simultaneous set/reset, pulse timing,
  and complete interconnected operation have not been validated against
  a physical machine.

[c_sheets_tb.v](c_sheets_tb.v) checks the address limit, cycle steal
priority, timer and IPL countdown, register selection, parity injection,
cycle gates, bootstrap selection, store key banks, normal ROS addressing,
and per-level zero and carry storage. [scanner_sheets_tb.v](scanner_sheets_tb.v)
checks the CSB phases, counter and priority registers. Run from the
repository root.

```sh
for top in c_sheets_tb scanner_sheets_tb; do
  iverilog -g2012 -Wall -Wno-timescale -s "$top" -o "/tmp/$top" docs/ald/*.v &&
    vvp "/tmp/$top" || exit 1
done
verilator --lint-only -Wno-MULTITOP -Wno-LATCH -Wno-UNOPTFLAT \
  docs/ald/ald_*.v docs/ald/c[mpqrsuvwxz][0-9]*.v
```

## Volume III D drawings

The [E08 index](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_DB_DZ_Vol3.pdf#page=1) lists 96 part numbers. The 92 modules below
cover pages 4–96, including both pages of DY001. The other four entries
are the [DZ001 socket listing](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_DB_DZ_Vol3.pdf#page=97), its [DZ001A addendum](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_DB_DZ_Vol3.pdf#page=98)
and the two [DZ002 socket listing entries](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_DB_DZ_Vol3.pdf#page=99) on pages 99–102.
These describe board positions and have no logic equations.

| Verilog | Scan | Function |
|---|---|---|
| [DB101](db101.v) | [4](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_DB_DZ_Vol3.pdf#page=4) | Connector wiring |
| [DF002](df002.v) | [5](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_DB_DZ_Vol3.pdf#page=5) | Local store, B and LAR |
| [DF003](df003.v) | [6](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_DB_DZ_Vol3.pdf#page=6) | Display registers |
| [DF008](df008.v) | [7](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_DB_DZ_Vol3.pdf#page=7) | ALU carry and sum |
| [DF009](df009.v) | [8](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_DB_DZ_Vol3.pdf#page=8) | ALU carry and sum |
| [DF971](df971.v) | [9](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_DB_DZ_Vol3.pdf#page=9) | TAR, Y bus and SAR |
| [DF974](df974.v) | [10](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_DB_DZ_Vol3.pdf#page=10) | Z register, bus and zero detect |
| [DF975](df975.v) | [11](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_DB_DZ_Vol3.pdf#page=11) | A register |
| [DF976](df976.v) | [12](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_DB_DZ_Vol3.pdf#page=12) | ALU and Z bus check |
| [DF977](df977.v) | [13](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_DB_DZ_Vol3.pdf#page=13) | Carry lookahead and holdover |
| [DG002](dg002.v) | [14](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_DB_DZ_Vol3.pdf#page=14) | Local store, B and LAR |
| [DG003](dg003.v) | [15](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_DB_DZ_Vol3.pdf#page=15) | Display registers |
| [DG008](dg008.v) | [16](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_DB_DZ_Vol3.pdf#page=16) | ALU carry and sum |
| [DG009](dg009.v) | [17](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_DB_DZ_Vol3.pdf#page=17) | ALU carry and sum |
| [DG971](dg971.v) | [18](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_DB_DZ_Vol3.pdf#page=18) | TAR, Y bus and SAR |
| [DG974](dg974.v) | [19](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_DB_DZ_Vol3.pdf#page=19) | Z register, bus and zero detect |
| [DG975](dg975.v) | [20](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_DB_DZ_Vol3.pdf#page=20) | A register |
| [DG976](dg976.v) | [21](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_DB_DZ_Vol3.pdf#page=21) | ALU and Z bus check |
| [DG977](dg977.v) | [22](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_DB_DZ_Vol3.pdf#page=22) | Carry lookahead and holdover |
| [DH002](dh002.v) | [23](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_DB_DZ_Vol3.pdf#page=23) | Local store, B and LAR |
| [DH003](dh003.v) | [24](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_DB_DZ_Vol3.pdf#page=24) | Display registers |
| [DH008](dh008.v) | [25](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_DB_DZ_Vol3.pdf#page=25) | ALU carry and sum |
| [DH009](dh009.v) | [26](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_DB_DZ_Vol3.pdf#page=26) | ALU carry and sum |
| [DH010](dh010.v) | [27](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_DB_DZ_Vol3.pdf#page=27) | ALU carry and sum |
| [DH011](dh011.v) | [28](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_DB_DZ_Vol3.pdf#page=28) | TAR, Y bus and SAR, bits 0.2–0.4 |
| [DH014](dh014.v) | [29](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_DB_DZ_Vol3.pdf#page=29) | Z register, bus and zero detect |
| [DH015](dh015.v) | [30](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_DB_DZ_Vol3.pdf#page=30) | A register |
| [DH016](dh016.v) | [31](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_DB_DZ_Vol3.pdf#page=31) | Parity prediction and add check |
| [DH017](dh017.v) | [32](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_DB_DZ_Vol3.pdf#page=32) | Carry lookahead |
| [DJ002](dj002.v) | [33](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_DB_DZ_Vol3.pdf#page=33) | Local store, B and LAR |
| [DJ003](dj003.v) | [34](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_DB_DZ_Vol3.pdf#page=34) | Display registers |
| [DJ008](dj008.v) | [35](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_DB_DZ_Vol3.pdf#page=35) | ALU carry and sum |
| [DJ009](dj009.v) | [36](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_DB_DZ_Vol3.pdf#page=36) | ALU carry and sum |
| [DJ010](dj010.v) | [37](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_DB_DZ_Vol3.pdf#page=37) | ALU carry and sum |
| [DJ011](dj011.v) | [38](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_DB_DZ_Vol3.pdf#page=38) | TAR, Y bus and SAR |
| [DJ014](dj014.v) | [39](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_DB_DZ_Vol3.pdf#page=39) | Z register, bus and zero detect |
| [DJ015](dj015.v) | [40](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_DB_DZ_Vol3.pdf#page=40) | A register |
| [DJ016](dj016.v) | [41](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_DB_DZ_Vol3.pdf#page=41) | Parity prediction and add check |
| [DJ017](dj017.v) | [42](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_DB_DZ_Vol3.pdf#page=42) | Carry lookahead |
| [DK002](dk002.v) | [43](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_DB_DZ_Vol3.pdf#page=43) | Local store, B and LAR |
| [DK003](dk003.v) | [44](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_DB_DZ_Vol3.pdf#page=44) | Display registers |
| [DK008](dk008.v) | [45](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_DB_DZ_Vol3.pdf#page=45) | ALU carry and sum |
| [DK009](dk009.v) | [46](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_DB_DZ_Vol3.pdf#page=46) | ALU carry and sum |
| [DK971](dk971.v) | [47](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_DB_DZ_Vol3.pdf#page=47) | TAR, Y bus and SAR |
| [DK974](dk974.v) | [48](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_DB_DZ_Vol3.pdf#page=48) | Z register, bus and zero detect |
| [DK975](dk975.v) | [49](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_DB_DZ_Vol3.pdf#page=49) | A register |
| [DK976](dk976.v) | [50](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_DB_DZ_Vol3.pdf#page=50) | ALU and Z bus check |
| [DK977](dk977.v) | [51](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_DB_DZ_Vol3.pdf#page=51) | Carry lookahead and holdover |
| [DL001](dl001.v) | [52](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_DB_DZ_Vol3.pdf#page=52) | TAR, Y bus and SAR |
| [DL002](dl002.v) | [53](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_DB_DZ_Vol3.pdf#page=53) | Local store, B and LAR |
| [DL003](dl003.v) | [54](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_DB_DZ_Vol3.pdf#page=54) | Display registers |
| [DL004](dl004.v) | [55](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_DB_DZ_Vol3.pdf#page=55) | Z register, bus and zero detect |
| [DL005](dl005.v) | [56](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_DB_DZ_Vol3.pdf#page=56) | A register |
| [DL006](dl006.v) | [57](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_DB_DZ_Vol3.pdf#page=57) | Parity prediction and add check |
| [DL007](dl007.v) | [58](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_DB_DZ_Vol3.pdf#page=58) | Carry lookahead |
| [DL008](dl008.v) | [59](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_DB_DZ_Vol3.pdf#page=59) | ALU carry and sum |
| [DL009](dl009.v) | [60](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_DB_DZ_Vol3.pdf#page=60) | ALU carry and sum |
| [DL010](dl010.v) | [61](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_DB_DZ_Vol3.pdf#page=61) | ALU carry and sum |
| [DM001](dm001.v) | [62](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_DB_DZ_Vol3.pdf#page=62) | TAR, Y bus and SAR |
| [DM002](dm002.v) | [63](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_DB_DZ_Vol3.pdf#page=63) | Local store, B and LAR |
| [DM003](dm003.v) | [64](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_DB_DZ_Vol3.pdf#page=64) | Display registers |
| [DM004](dm004.v) | [65](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_DB_DZ_Vol3.pdf#page=65) | Z register, bus and zero detect |
| [DM005](dm005.v) | [66](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_DB_DZ_Vol3.pdf#page=66) | A register |
| [DM006](dm006.v) | [67](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_DB_DZ_Vol3.pdf#page=67) | Parity prediction and add check |
| [DM007](dm007.v) | [68](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_DB_DZ_Vol3.pdf#page=68) | Carry lookahead |
| [DM008](dm008.v) | [69](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_DB_DZ_Vol3.pdf#page=69) | ALU carry and sum |
| [DM009](dm009.v) | [70](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_DB_DZ_Vol3.pdf#page=70) | ALU carry and sum |
| [DM010](dm010.v) | [71](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_DB_DZ_Vol3.pdf#page=71) | ALU carry and sum |
| [DN001](dn001.v) | [72](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_DB_DZ_Vol3.pdf#page=72) | M bus, OP and SDR |
| [DN002](dn002.v) | [73](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_DB_DZ_Vol3.pdf#page=73) | M bus, OP, SDR and spare selector |
| [DN003](dn003.v) | [74](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_DB_DZ_Vol3.pdf#page=74) | SDR and shift right to A bus |
| [DN004](dn004.v) | [75](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_DB_DZ_Vol3.pdf#page=75) | OP register drivers |
| [DN005](dn005.v) | [76](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_DB_DZ_Vol3.pdf#page=76) | OP register indicators |
| [DP991](dp991.v) | [77](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_DB_DZ_Vol3.pdf#page=77) | M bus, OP and SDR |
| [DP992](dp992.v) | [78](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_DB_DZ_Vol3.pdf#page=78) | OP and SDR parity |
| [DP993](dp993.v) | [79](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_DB_DZ_Vol3.pdf#page=79) | Memory store selection and parity |
| [DP994](dp994.v) | [80](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_DB_DZ_Vol3.pdf#page=80) | SDR and shift right to A bus |
| [DQ001](dq001.v) | [81](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_DB_DZ_Vol3.pdf#page=81) | M bus, OP and SDR |
| [DQ002](dq002.v) | [82](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_DB_DZ_Vol3.pdf#page=82) | M bus, OP, SDR and spare selector |
| [DQ003](dq003.v) | [83](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_DB_DZ_Vol3.pdf#page=83) | SDR and shift right to A bus |
| [DQ004](dq004.v) | [84](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_DB_DZ_Vol3.pdf#page=84) | OP register drivers |
| [DR991](dr991.v) | [85](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_DB_DZ_Vol3.pdf#page=85) | M bus, OP and SDR |
| [DR992](dr992.v) | [86](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_DB_DZ_Vol3.pdf#page=86) | OP and SDR parity |
| [DR993](dr993.v) | [87](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_DB_DZ_Vol3.pdf#page=87) | Memory store selection and parity |
| [DR994](dr994.v) | [88](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_DB_DZ_Vol3.pdf#page=88) | SDR and shift right to A bus |
| [DS001](ds001.v) | [89](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_DB_DZ_Vol3.pdf#page=89) | SAR connectors and byte 1 parity |
| [DS002](ds002.v) | [90](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_DB_DZ_Vol3.pdf#page=90) | Store and sense drivers |
| [DS003](ds003.v) | [91](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_DB_DZ_Vol3.pdf#page=91) | Storage connectors |
| [DS004](ds004.v) | [92](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_DB_DZ_Vol3.pdf#page=92) | Store and sense drivers |
| [DS005](ds005.v) | [93](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_DB_DZ_Vol3.pdf#page=93) | Storage connectors |
| [DW001](dw001.v) | [94](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_DB_DZ_Vol3.pdf#page=94) | Control signal terminations and ground ties |
| [DY001](dy001.v) | [95–96](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_DB_DZ_Vol3.pdf#page=95) | Bias and service rails on B3 and B4 |

### Standalone ALD instruction execution

Run `make check-ald-execute` or `make wave-ald-execute` from the repository
root. The latter writes `build/ald/execute.vcd`. Both compile only sources
in this directory. The [execution wrapper](execute.v) connects CC timing,
CA/CD decode, CL register selection and branching, CF operand controls,
CS strobes and CZ conditions to one instance of the Volume III datapath.
The instruction and operand paths share OP, SDR, SAR, TAR and local storage.
The separate hybrid IPL backplane shares the passive frame connector
wiring and retains its RTL cycle source.

The [fixture](execute_tb.v) pulses test reset, seeds TAR at `00100` and
sets R0–R7 to `00100`–`00107` with odd parity. It releases the initialization
overrides before A.T0. For the first 13 instructions the fixture supplies
one sense word per machine cycle in execution order. No control strobes or register updates come
from the fixture during execution. This is a sequence of test vectors,
so a branch checks the resulting address without fetching from a RAM.

The first 13 instructions take 16 machine cycles. Check `cycle` at each oscillator
edge (100/010/001 for I1/I2/I3), then inspect OP, SAR, TAR, branch decision,
last cycle and the actual local store contents at D.T3. The sequence covers
immediates, register add/subtract, XOR, register load, compare, taken and
untaken conditional branches and both directions of unconditional branch.
A halfword load through R2 reads `BEEF`. A fullword load through R4 uses
`2345` and `ABCD` at `00104` and `00106` to form `1ABCD` in R1.

### Storage call and M-bus timing

Run these targets from the repository root.

| Target | Checks or trace files |
|---|---|
| `make check-ald-storage-clock` | Connected clock bench and instruction bench, including store calls |
| `make check-ald-mbus` | 1,024 CS005 byte-selection vectors and the instruction bench |
| `make wave-ald-clock` | `build/ald/clock.csv` and `build/ald/clock.vcd` |
| `make wave-ald-mbus` | `build/ald/mbus.vcd` and `build/ald/execute.vcd` |

The [IBM maintenance manual](../../requirements/SY27-0107-6_3705_MLM_Vol_1_May1979.pdf#page=221)
FET storage chart 7-250 and description 7-230 specify one read on every
A and one write on C only for a store. F time coincides with C for FET
storage (6-030). These are raw calls at CC007 w542, before the memory
reset gate on CM001. An idle CCU with a running phase ring still has A
time. Do not treat a raw read as instruction retirement or as OP capture.

| 8 MHz phase | Interval from A.T0 | `storage_call_n` | `clock.csv` call |
|---|---|---|---|
| A | 0–250 ns | 0 | 1 |
| B | 250–500 ns | 1 | 0 |
| C | 500–750 ns | 0 on store, 1 otherwise | 1 on store, 0 otherwise |
| D | 750–1000 ns | 1 | 0 |

[CC001](cc001.v) AF sends negative F time to [CC007](cc007.v) AF.
BC and BD decode active-low T0 and T2. BF and CA reset the call and
precondition stages respectively. FD and FB model the OR feedback
as set-dominant holds with explicit card-test initialization. The
clock bench samples 56 A reads and eight C writes, checks pulse widths
and exercises idle, instruction and cycle-steal phases. In
[execute.v](execute.v) the CD002 instruction store condition passes
through CQ001 w317. The [frame test](#frame-storage-transactions) follows
the calls through CM001 and CM003 to the memory cable.

[CS005](cs005.v) w401 supplies the I1.B timing input of CS007. At the
execution boundary w536 and w507 gate positive sense bytes 0 and 1
(high and low) and w546 and w525 gate the corresponding Z bytes. All
four enables are negative. The stand-alone [selector test](cs005_tb.v)
covers fetch, BX, bad address, panel store, cycle steal and bootstrap
combinations. The integrated fixture checks I1.B at each phase and OP
retention through I2/I3. Adapter grants are inactive in that fixture.

**Simulation assumptions.** The waveforms establish phase-level behavior
at 8 MHz. The following internal timing details still require independent
card-level verification.

* The ideal NT divider and CH can change in the same delta cycle. BC/BD
  use BA's settled T2+T3 pair and complement (408/410) for the FE term
  labeled LIKE T2+T3 on drawing 50. This models normal run without an
  arbitrary gate delay. Oscillator skew, the physical FE taps 104/106
  and clock-step operation remain unverified.
* Drawing 99 labels BB as I1.B. The AH/BB model samples negative I1.XA
  at T0 and transfers the prior sample at the next T0. The selector
  interprets the bottom SJ output as complementary to the positive I1.B
  outputs and disables selection for a bad address. The exact FL latch
  overlap and SJ card implementation remain provisional. CS005 now drives
  DS002/DS004 directly.

### Frame storage transactions

`make check-ald-store` runs the execution bench and an isolated
[loopback test](store_tb.v) with 288 walking-bit, extension-select and
sense-gate combinations. `make wave-ald-store` writes `build/ald/execute.vcd`
and `build/ald/store.csv`. The CSV contains 416 settled phase samples of
the second sequence. Filter for `call=1` and `store_new=1` to see write
data at each C.T0–C.T3. The trace gives the word index and byte SAR in hex.

The fixture continues without reseeding after the first 13 instructions.
It supplies a fixed response for each frame word address on A.T0, holds
the response through operand capture, and observes writes without changing
the table. The ALDs fetch 12 more instructions this way. The test checks
26 reads and seven writes, OP retention, untouched registers, return to the
next instruction address, and odd parity for each output byte. It checks
data and address at all four settled phases of each write call. No RAM
or execution RTL is linked.

* [CM001](cm001.v) uses AA's R output as the enable for AD and AC.
  Requiring the reset state here suppressed both calls. The model now
  agrees with the A and C calls on chart 7-250 at phase resolution.
  Release reset before D.T2 to clear memory reset before the first A.
  In normal run `frame_mem_reset` is high at D.T0–T1. The modeled
  `frame_store_new` spans B.T2–C.T3 for stores. These settled phases do
  not include propagation delay, setup time or hold time.
* CM003 selects frame 1. [DS001, DB101 and AM001](frame_sheets.v)
  present the positive word address `frame_address[17:1]`, call and
  controls. The low SAR bit stays in the CCU. An asserted `frame_call`
  with `frame_store_new` low denotes a read. Both high denote a write.
* The same [connector wiring](frame_sheets.v) serves the hybrid and
  execution wrappers. The hybrid keeps its external cycle source.
  Execution uses the existing SDR, SAR and OP. DS002/004 gate the two
  sense bytes under CS005. [DP993 and DR993](store_sheets.v) select
  SDR bits and generate store parity. DS003/005 and AM002 carry negative
  data and positive parity. The wrapper exposes positive `write_data`
  and `write_parity[1:0]` for the even and odd bytes respectively.

With R1 = `1ABCD` the fixture observes the following writes. Character
stores merge the untouched byte from the A read into SDR. The fullword
store writes the low halfword first. In I3 CS004 w264 selects SDR X on
DR993, preserving the upper 14 bits of the extension word.

| OP | Cycle | Byte SAR | Read | Write |
|---|---|---|---|---|
| 2181 | I2 | 102 | 5AA5 | ABCD |
| 4182 | I2 | 106 | 6B39 | ABCD |
| 4182 | I3 | 104 | 9BD2 | 9BD1 |
| 2880 | I2 | 102 | 5AA5 | ABA5 |
| 2881 | I2 | 103 | 5AA5 | 5AAB |
| 2980 | I2 | 102 | 5AA5 | CDA5 |
| 2981 | I2 | 103 | 5AA5 | 5ACD |

The next four character loads exercise both destination bytes from
both address parities. Halfword and fullword loads produce `05AA5` and
`26B39` from the unchanged response table.

### Address sequencing and parity

Run `make check-ald-address` for the execution suite and the [boundary
bench](address_tb.v). Run `make wave-ald-address` for the call log and
`build/ald/address.vcd`. The 18 calls use known sense words in sequence.
Every asserted read phase checks the word address, SAR low bit and odd
parity of SAR X, 0 and 1. At A.T0, TAR equals the requested byte address.
R0 advances by A.T3 and holds the return PC during operands. At D.T3 the
test checks SAR, TAR, R0 and the decoded final-cycle signal.

* Sequential addresses cross `000FE → 00100`, `0FFFE → 10000` and
  `3FFFE → 00000`. Relative branches cross the 16-bit boundary in both
  directions. Two loads into R0 exercise register-indirect transfers.
* Displacements from R2, R4 and R6 give a halfword at `10004`, a fullword
  at `20000` and `20002`, and an odd character at `30001`. These test
  address formation with all 18 bits visible. The frame selection and
  installed storage size are still fixed as described above.

`make check-ald-parity` runs the datapath, connector and execution tests
and [21 parity trials](parity_tb.v). `make wave-ald-parity` writes
`build/ald/parity.vcd` with OP, SDR, ALU, IPL request and Z faults. The
[monitor](storage_checks.v) uses CV001 and DS001 for SAR, DP992/DR992
for OP, DP993/DR993 for SDR, and the original ALU and B checks. CK003
qualifies the checks. CK006 captures the first fault and CK007 produces
the immediate request in parallel. Unused error groups remain inactive.

| Source | CK003 check window in these runs | Fault trials |
|---|---|---|
| OP | BX.T1 (C.T1) | Each incoming byte parity |
| SDR | T2 with I1.B inhibit released | Each incoming operand parity held through C.T1 |
| SAR | A.T2 | X, 0 and 1 parity |
| B | T3 with I/O inhibits inactive | X, 0 and 1 parity |
| ALU and A | T0 capture, T2 report | Two prediction lines and A X parity |

The monitor samples the settled T3 result entering T0, before the next
operands can replace it. CK006 sees settled CK003 outputs at the end of
each phase. This ordering avoids zero-delay races. It remains a modeling
assumption pending physical timing measurements. The first A phase has
no preceding result or initialized SDR, so the monitor arms at its end.
The fixture checks lockout by introducing a second SAR fault after OP
capture, checks reset and verifies that a B-time ALU error is inhibited.
Sense parity normally comes from AM002's simulated memory inputs. The
fault trials invert cable parity without changing the corresponding data.

#### Machine check and diagnostic controls

The [execution fixture](execute.v) uses the following Volume II paths.

* CK003 feeds CK006 and CK007 (pp. 63, 66–67). CK006 w203 drives CU006
  w23 and appears inverted as `machine_check`. CK007 w404 drives CU006
  w26. This request can disappear while first-fault status remains set.
* CU005 and CU006 (pp. 105–106) start in test and check-stop modes.
  The fixture pulses reset to model not-initialized status, with a
  process-mode panel, no storage scan and IPL2 inactive. CU006 w203
  drives CC008 w80 (p. 51). The trials observe `hard_stop` on the fault
  phase and no new instruction grant after the current instruction.
  After a transient SAR fault, CHECK RESET clears CK006 while the stop
  persists. START CD during BX releases the stop and I1 resumes.
* OUT 79 with low byte `08` enables bypass. A SAR fault still sets CK006
  but leaves the stop clear. Low byte `80` clears check-stop mode.
  The same fault raises CU006 w239 (`check_ipl`), the request toward
  CU010 (p. 109). The fixture ends at the request. It does not initiate
  IPL or dispatch a priority interrupt.

With `ENABLE_OUT78=1`, CK001 and CK002 (pp. 61–62) drive the diagnostic
pins of the Volume III cards. CK001 lacks a reset input. The fixture
supplies a zero command on Z at the first A.T0, then waits through its
firing sequence. Ordinary runs tie the injection pins inactive. For
subsequent commands the tests execute immediate instructions to produce
Z and pulse the decoded OUT 78 or OUT 79 input externally at D.T3.
These tests do not exercise OUT instruction decoding.

| OUT 78 Z value | Observed effect |
|---|---|
| `0020` | A errors in X, 0 and 1 at I1.D, captured after the next A.T2 |
| `0100` | CK002 mask bit 0 (IBM bit 7) changes the B1 feed, with X and byte 0 checks on this vector |
| `0040` | All three Z parity bits invert at writeback. The later B read detects the fault |
| `0080` | Both outgoing store parity pins invert during I2. No local error is expected without a return path |
| `0020` after OUT 79 `0010` | Test mode off inhibits injection |

Drawing corrections include the unwedged TAR parity inputs on DF971,
DG971 and DK971, the positive sense parity inputs at DS002/004 pin 42,
and direct tie inputs on DJ016/DM006. DF974, DG974 and DK974 supply the
B checks in X-positive and 0/1-negative polarity. CF001, CF002, CF003
and CS006 now drive the A parity gates. The spare DP993 X inputs are
modeled as an inactive combination. The 294 arithmetic/logic sets
check the Z parity bits, B parity and predictor outputs at writeback.
The earlier raw XOR discrepancy is resolved for the exercised vectors.

### Execution model limits

* The fixture selects level 1, continuous instruction grants and FET
  memory. Interrupts, cycle steal and external I/O are inactive. Panel
  actions are limited to the controls above. CC001 uses the simulation seed.
* The [storage timing](#storage-call-and-m-bus-timing) tests cover
  normal-run phase behavior. The RAM tests cover selected T0 sampling
  offsets. Physical timing and full diagnostic behavior remain unverified. The machine-check
  tests exclude INDATA injection, non-parity exceptions and the IPL
  sequence following a check.
* This regression covers the listed instructions only. The full
  instruction set and equivalence to production RTL remain open.

## Standalone 18-bit datapath

[ald_datapath](datapath.v) connects 72 Volume III sheets in a separate
simulation top. It accepts raw controls at the C-sheet boundary. The hybrid
IPL backplane and its wiring inventory still describe the earlier machine.
The execution wrapper shares these register instances with the storage
interface.

Run `make check-ald-datapath` or its alias `make check-ald-registers`.
`make wave-ald-datapath` writes `build/ald/datapath.vcd`. The
[testbench](datapath_tb.v) also runs under `make check-ald`. It compiles
without the RTL CCU. Only the testbench performs behavioral arithmetic.

| Wiring | Function |
|---|---|
| [Local store](local_store_sheets.v) | Seven 32×3 arrays hold 18 data and three odd parity bits per address. The 002 sheets select local storage or Y, latch B and LAR and provide both B feeds. |
| [Operand registers](operand_sheets.v) | DN–DR supply M, OP, SDR and shift gates. DF–DM latch the A bus and supply the matching B strobes. |
| [ALU](alu_sheets.v) | Eighteen dual ALU slices, seven lookahead sheets, the parity and selector gates, Z holds, carry holds and zero detection. |
| [Transfers](transfer_sheets.v) | ADBUS or TAR drives Y. Y feeds SAR and B. Z feeds TAR. |

Positive data bit 17 corresponds to X.6 and bit 0 to IBM 1.7.
Byte controls from bit 2 to 0 select X, byte 0 and byte 1. The seven
`carry` outputs from bit 6 to 0 are the DM, DL, DK, DJ, DH, DG and DF
lookahead results after 3, 6, 8, 11, 14, 16 and 18 bits. Each group
computes both possible sums. The Z selectors use the incoming group carry.
`gate_sdr[6:0]` enables X.6–7, 0.0–4, 0.5–7, 1.0, 1.1–5, 1.6 and 1.7
respectively. The shift inputs for 0.0 and 1.0 come from the fixture.
Drive sense low during Z to M transfers.

The bench applies the following levels to all three byte lanes.
A in the left column means the value before the A register complement.
The table documents the test controls for the existing gate equations.
Instruction decode and sequencing are still separate work.

| Result | Complement A | AND | OR | ADD | Exclusive OR all | Carry in |
|---|---|---|---|---|---|---|
| B + A + carry | 0 | 0 | 0 | 1 | 0 | 0 or 1 |
| B − A | 1 | 0 | 0 | 1 | 0 | 1 |
| A AND B | 1 | 1 | 0 | 0 | 0 | 0 |
| A OR B | 1 | 0 | 1 | 0 | 0 | 0 |
| A XOR B | 0 | 1 | 1 | 0 | 1 | 0 |

The 294 operand sets include directed carry chains, every bit position
and pseudo-random pairs. A ripple reference checks all seven carry
boundaries for addition. The storage test fills all addresses before
readback to detect aliases, then walks ones and zeros through all 576
data cells and checks stored parity. It also checks register holds,
immediate fields, constants, byte crossing and right shifts.

The final timed transfer connects CC007 w415 to the A/B strobe and CC006
w212–214 to the Z strobes. CC006 w168, w156, w103, w117 and w131 feed the
five low-true subset selects directly. The test changes the requested
address after T0, captures operands at T0–T1, captures Z at T2–T3 and
writes through w149 at T3. It reads the neighbor and the destination back.

The fixture supplies ADBUS parity, seeds the timing ring, disables forced
errors, spare selectors, CCU INDATA and INBUS and leaves CF003 parity
injection inactive. The FLOAT and local store timing assumptions below
apply. See [address sequencing and parity](#address-sequencing-and-parity)
for the integrated checks. The tests verify functional data transfers
under these stimuli. They do not establish original gate delays, timing
of instruction strobes or independent instruction execution.

### D sheet modeling notes

* Each module stands alone. DH011 uses signal names and bit indices 2
  through 4 because the sheet has no numbered nets. Its suffix `_n`
  denotes negative polarity.
* PH and gated register stages use level-sensitive holds. The local
  store on each 002 sheet from DF through DM is a 32 by 3 array with
  asynchronous read and a falling-edge write. Address and data are
  active low. The model assumes the unused select and reset inputs
  are both low during normal operation. Drive the FLOAT pins explicitly.
  The store and registers start unknown. Write timing, reset behavior
  and simultaneous read/write behavior are modeling assumptions.
* DW001 treats resistor inputs as loads and tie-downs as logic zero.
  DY001 maps caller-supplied rail values to numbered service wires.
  Neither model simulates voltages or line loading.

[d_sheets_tb.v](d_sheets_tb.v) checks both ALU paths, three-bit carry
lookahead, all 32 DF002 addresses, B-register gating, DS003 pin mapping,
Z selection and transfers through TAR, SAR, OP and SDR. These checks
exercise representative sheets. They do not establish equivalence for
every drawing. Run from the repository root.

```sh
iverilog -g2012 -Wall -Wno-timescale -s d_sheets_tb -o /tmp/d_sheets_tb docs/ald/*.v &&
  vvp /tmp/d_sheets_tb
verilator --lint-only -Wno-MULTITOP -Wno-LATCH -Wno-UNOPTFLAT \
  docs/ald/ald_*.v docs/ald/d[a-z][0-9]*.v
```
