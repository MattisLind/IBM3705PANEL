# Informer 213 bench

This subproject uses the Lumigus LI-XS6V20 V2.0 as a one-line
3705 bench. The first terminal is the Informer 213 on SDLC. The
Pico 2 will replay CA2 commands and collect the channel log over
SPI. The FPGA will run the CCU, CA2, scanner and NCP, using the
onboard SRAM. The later Alfaskop BSC connection is a separate
milestone. The common controller RTL lives in [rtl](../../rtl).

## Board and first image

The supplied `LI-XS6V20_SCH.pdf` shows an XC6SLX9-2TQG144C,
a 50 MHz oscillator on P56 and 3.3 V FPGA I/O banks on sheet 2.
Sheet 4 shows U401, IS61LV25616, with 256K × 16 storage
(512 KiB) and separate active-low byte enables. Check the
fitted part and board revision before programming. P402 exposes
the SRAM address and data nets. Use P401 for bench signals.

**Measured PCB routing** on the bench board differs from the schematic.
P99 connects to U401 pin 28 (NC). The scope, smoke and JTAG tests all use
the following assignments from `sram_smoke.ucf`.

| Data bit | FPGA pin | U401 pin | JTAG input cell |
|---|---|---|---|
| D8 | P100 | 29 | 581 |
| D9 | P101 | 30 | 584 |
| D10 | P102 | 31 | 587 |
| D11 | P105 | 32 | 611 |

P105 also connects to the header. Leave it free of external drivers during SRAM tests.

```sh
make -C benches/informer213 check
# With Xilinx ISE 14.7 on PATH
make -C benches/informer213 bitstream
```

The bitstream target writes into `build/informer213/sram-smoke`.
Review the timing report before loading the image via JTAG.
This standalone image overwrites all onboard SRAM and tests each
word with an address-derived pattern and its complement. At
50 MHz it allows 80 ns for each setup, access and hold interval.
`check` simulates both a passing sweep and an injected corrupt read.
Board-level SRAM timing and independent byte writes are later checks.

| Signal | P401 pin | FPGA pin | Use |
|---|---:|---|---|
| Reset_n | 1 | P141 | Pull-up in the UCF. Momentarily ground to rerun. |
| Passed | 2 | P140 | High after both patterns pass. |
| Failed | 3 | P143 | High on the first failure. |

Use the board ground for the reset and measurement probes. The board
DONE LED is a configuration indicator.

## V.24/V.28 breakout

See the [combined wiring list](wiring.md) for the Pico 2 W and
SyncDongle pin assignments and power connections.

Use a MAX3232 powered at 3.3 V with the charge-pump capacitors
specified for the exact part. One chip provides two line drivers
and two line receivers. Count channels by direction before buying
or wiring modules. Budget TXD, RTS and DTR out and RXD, CTS, DSR
and DCD in if all the scanner leads are used. Allow a converter
channel for each required synchronous clock. Two MAX3232s can
cover the listed data and control leads and one more outbound
signal. Add receiver capacity if the clock arrangement requires
more than four inbound signals. Verify the Informer connector
pinout, signal direction and clock source on the actual unit before
making a cable. Probe logic levels on the FPGA side of the transceivers.
[TI MAX3232 datasheet](https://www.ti.com/lit/ds/symlink/max3232.pdf)

## Bring-up after SRAM

1. Reuse the scanner's line 020 interface. Select the receive and
   transmit clock edges from the measured physical link. Convert them
   into synchronous bit enables and verify input synchronization and
   clock-to-data timing with an oscilloscope or logic analyzer.
2. Connect Pico SPI, an event line, and a shared capture trigger.
   Keep CCWs, data and response status at the existing CA2 handshake.
   Check cold LOAD against the saved replay before attaching the terminal.
3. Attach the Informer at a supported low line rate. Record
   SNRM, UA and the first RR with raw data and clocks in both
   directions. Correlate with scanner service, ICWs and channel events.
   Independently verify the FCS and preserve the capture for replay.
   The [existing SDLC bridge experiment](../../PLAN.md#optional-live-terminal-experiment)
   is a reference for the hardware setup. Capture at the physical
   interface to retain the terminal's original frames.

The SRAM tests are standalone images. The Pico transport, line clock
interface and integrated CCU/CA2 image are pending.

## Single-pattern SRAM data test

`make -C benches/informer213 data-bitstream` builds
`build/informer213/sram-data-test/sram_data_jtag.bit` for the
XC6SLX9-2TQG144. Load the bitfile into FPGA configuration RAM via JTAG.
The test writes `0xAAAA` once at **SRAM word address zero**, reads it
back, and stops. It starts on configuration and restarts when P401
pin 1 is pulled low and released.

At 50 MHz, the FPGA holds address and write data stable for one
20 ns clock before asserting WE, keeps WE asserted for one clock,
and holds the bus for one clock after deasserting WE. The FPGA then
releases the data bus for one clock before enabling the SRAM read.
The address remains zero throughout. The test samples the read
after four clocks of access.

Connect an external LED with a series resistor to P401 pin 2
(FPGA P140). A matching read toggles this output once. P401 pin 3
(P143) stays high after a mismatch. The onboard DONE LED indicates
FPGA configuration.

Select Spartan-6 USER1 (IR `0x02`, 6 bits) and read a 96-bit data
register, least significant bit first. For example, with an OpenOCD
session that has already defined the FPGA TAP as `xc6.fpga`:

```tcl
irscan xc6.fpga 0x02
drscan xc6.fpga 96 0
```

| Bits | Field |
|---|---|
| 95:84 | Signature `0x370` |
| 83:68 | Expected XOR actual |
| 67:52 | Actual word |
| 51:36 | Expected word |
| 35:19 | Mismatch count, 0 or 1 |
| 18:2 | Number of tested patterns |
| 1 | Mismatch |
| 0 | Results ready |

Until completion, the register returns the signature and zero status.
A passing result reads `3700000aaaaaaaa000000005`. The completed
register stays readable until reset. Run
`make -C benches/informer213 data-check` for the timing and fault
simulation.

## Continuous SRAM oscilloscope test

Run `make -C benches/informer213 scope-check` to simulate the waveform.
With ISE 14.7 on PATH, `make -C benches/informer213 scope-bitstream`
builds `build/informer213/sram-scope/sram_scope.bit` for SPI startup.
The image overwrites all SRAM, starting about 1.31 ms after configuration.
Each transaction writes the low 16 bits of word address A, then reads
the 18-bit complement of A and expects the low 16 bits of that read
address. All 16 data bits must change between the write and valid read.
Writes count up from 0x00000 to 0x1FFFF, then down from 0x3FFFF to
0x20000 and repeat. This pairs each read with a write exactly 131,072
transactions earlier (47.186 ms between transaction starts).
During the first 131,072 transactions the upper half has unknown contents,
so both result pulses stay low. Comparisons continue across subsequent
wraps, even after a mismatch. Both byte enables stay low.

**Disconnect the smoke-test reset jumper.** All three signals below are
3.3 V outputs. Use a board ground for the probe return. Neither P401 nor
P402 includes a ground pin.

| P401 | FPGA | Active-high pulse | Time from trigger |
|---:|---|---|---|
| 1 | P141 | Cycle trigger | 0–20 ns |
| 2 | P140 | Read matches low 16 read address bits | 320–340 ns |
| 3 | P143 | Read differs from low 16 read address bits | 320–340 ns |

Start with a rising-edge trigger on P401 pin 1 and 50 ns/div.
For intermittent errors, trigger on pin 3 with at least 320 ns of pretrigger.
Sheet 5 shows A0 on P402 pin 2, D0 on pin 5 and D1 on pin 8.
D0 should follow A0 and D1 should follow A1 during the write and valid read.
The write and read addresses are complementary even at half-sweep boundaries.
The FPGA releases the data bus throughout the read. A floating bus may
retain its last voltage.

| Time (ns) | Expected event at 50 MHz, before pin and trace delays |
|---:|---|
| 20 | Drive address and write data |
| 40 | CE# low (U401 pin 6) |
| 60–100 | WE# low (U401 pin 17) |
| 120 | CE# high |
| 140 | Release address and data |
| 180 | Drive the complemented address |
| 200 | CE# low |
| 220–260 | OE# low (U401 pin 41). Sample data at 260 ns |
| 280 | CE# high |
| 300 | Release address |
| 320–340 | Pulse one result output after warm-up, then advance |
| 360 | Next trigger |

### Scope counters over JTAG

Each valid comparison increments the 32-bit checked count. Each incorrect
word also increments the 32-bit mismatch count once, regardless of how
many bits differ. Both start at zero on configuration, exclude warm-up,
and wrap modulo 2^32. At 50 MHz the checked count wraps after about
25 minutes 46 seconds. Subtract successive decoded readings modulo 2^32.

Select USER1 (six-bit instruction 0x02) and capture 80 bits, LSB first.
Capture freezes the scan register only. Reading it leaves the test and
counters running. The two counts cross into TCK independently and may
differ by one transaction near an update.

| Bits | Field |
|---|---|
| 79:64 | Signature 0x3705 |
| 63:32 | Checked count, Gray encoded |
| 31:0 | Mismatch count, Gray encoded |

Decode each 32-bit field independently after verifying the signature.

```python
def decode_gray(value):
    for shift in (1, 2, 4, 8, 16):
        value ^= value >> shift
    return value
```
