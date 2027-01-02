# Informer 213 bench

The Raspberry Pi 3 runs Hercules and connects over SMI to the Lumigus
LI-XS6V20 V2.0. The XC6SLX9 runs the 3705 RTL and N16A using onboard
SRAM. [N16A reached ACTIVE](#physical-run-on-2027-01-02) on this bench.
The next milestone is a real SDLC connection via SyncDongle.

See the [terminal bring-up plan](terminal.md) for the Informer 213 and
IBM 3174 with a 3178, and the [Pi 3 wiring](pi3-wiring.md) for this setup.
The Pico wiring below describes an earlier alternative.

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

## Pi 3 SMI to SRAM

Use the P401 mapping in [pi3-wiring.md](pi3-wiring.md). Run
`make -C benches/informer213 smi-check` for simulation or `make -C benches/informer213 smi-bitstream`
with ISE 14.7 on PATH to produce `build/informer213/smi-sram/smi_sram.bit`.
Keep both strobes inactive during GPIO setup.

| SMI SA | 16-bit read or write |
|---|---|
| 0 | SRAM word address A15..A0 |
| 1 | A17..A16 in bits 1..0. Upper bits read zero and writes ignore them. |
| 2 | Both bytes of the selected SRAM word, without increment |
| 3–63 | Writes ignored, reads undriven |

Both registers start at zero and capture on the rising edge of SWE_N.
For a destructive bank test, write 0x1234 to SA0. For each bank b from 0 to 3,
write b to SA1 then 0xA550 + b to SA2. Select each bank again and check SA2
against its own value. Repeat with inverted data and at offsets 0 and 0xFFFF.

Use single 16-bit cycles. Start with long setup, strobe and hold intervals.
SA must remain stable throughout each cycle. Allow for FPGA propagation
in both directions plus SRAM access time before sampling. SWE_N uses general
routing, so allow extra SD and SA hold time for address writes. At SA2 the
FPGA drives SRAM DQ whenever SOE_N is high, including write setup and hold.
Check for brief contention at read release while the SRAM turns off its
outputs. Verify OE, WE and DQ on a scope before increasing speed.

### Full SRAM sweep on the Pi

Load smi_sram.bit into volatile FPGA configuration first. Reserve GPIO0..23
and SMI exclusively for this test (no kernel SMI driver or serial console).
Start with GPIO0..23 as inputs. On a Pi 3 Model B with /dev/mem access run

```sh
cc -O2 -Wall -Wextra -o smi_sram_test smi_sram_test.c
sudo ./smi_sram_test
```

The program temporarily selects ALT1 and 16-bit direct transfers with a
50 MHz SMI clock, 10 setup, 20 strobe, 10 hold and 8 pace clocks. It releases
the pins and stops the clock on normal exit. It overwrites all 256K words,
leaving 0xFFFF after a successful run. Each pattern is fully written before
verification. Uniform fills alone cannot detect address aliasing.

Run `make smi-host-check` in this directory for a local software model
without peripheral access. The model tests the sweep logic only.

For a destructive timing sweep run `sudo ./smi_sram_test --sweep` with
the same FPGA image. Stages 0–8 reduce setup/strobe/hold/pace from
10/20/10/8 to 1/1/1/1 in nominal 20 ns clocks for both reads and writes.
Each stage adds an address-dependent fill after the four uniform patterns
and stops on the first mismatch. A completed sweep leaves this last fill
in SRAM. Stage durations include software overhead. A passing stage tests
direct transfers only and does not establish a timing margin for bursts.

## FPGA Write IPL and N16A

Run `make -C benches/informer213 ipl-bitstream` from the repository root.
It first runs the Write IPL simulation and then builds smi_ipl.bit in
the printed build directory. See [ISE networking](../../docs/resource-usage.md#informer-213-and-docker-networking).
This image uses the 50 MHz oscillator divided by four, a 100 ms timer,
128 KiB controller storage and idle serial inputs. Reconfiguration and
IPL overwrite SRAM. Use volatile JTAG only.

The Pi uses direct SMI timing 10/20/10/8. SA0 reads 3705 hex and
writes LOAD in bit 0. SA1 writes count and reads status. Bits 15..12
are LOAD, hard stop, CPU fault and adapter error. Bits 11..7 indicate
tag, data, response valid, input ready and command ready. Write SA2
to issue a command and SA3 for each input byte. Read the response
byte at SA2 and write SA4 to consume it. SA3 reads PC low and SA4
reads the level shifted left two bits plus PC high.

Copy smi_channel.c, smi_direct.h, allow-bench.sh, hercules_ipl.py,
start.rc and the bitfile into a dedicated Pi directory. Compile with
`cc -O2 -Wall -Wextra -o smi_channel smi_channel.c`. Inspect the setup
script before running `sudo sh allow-bench.sh`. This grants mattis
ownership of the attached USB cable and installs a persistent sudo rule
for the root-owned helper. Unplug the cable and run
`sudo rm /etc/sudoers.d/informer-channel /usr/local/sbin/informer-channel`
when retiring the bench.

Check GPIO0..23 are inputs, exclusive to SMI and free of serial console
use. Confirm the XC6SLX9 with `xc3sprog -c xpc -j`, then load with
`xc3sprog -c xpc smi_ipl.bit`. Use the project Hercules installation
in ~/hercules-project. In a disposable directory containing copies of
build/host/ncp/{mvs.cnf,dasd} and start.rc, create empty prt, pch, log
and jcl directories and jcl/dummy. Run `python3 -u hercules_ipl.py >wire`.
For a standalone check substitute scripts/host/smoke.cnf and smoke.rc
as mvs.cnf and start.rc. Inspect wire and console.log. The 14-byte
test expects 0C. For N16A check the final four-byte Write returns 8C
and check VTAM activation separately. This bench does not connect
terminals.

### Physical run on 2027-01-02

The Pi 3 and XC6SLX9 passed the 14-byte Hercules smoke IPL (status 0C).
The MVS run issued a 264-byte Write IPL followed by the loader traffic,
including 158 ordinary Writes. The last four-byte Write returned 8C.
VTAM reported IST270I at 15.41.00 and IST093I N16A ACTIVE at 15.41.17
(guest clock). L16A23 and L16A20 each reported IST631I with idle serial
inputs. The bridge received ten channel Reads after the two Sense
responses. Hercules was stopped after activation and GPIO0..23 returned
to input mode. The configuration flash was left unchanged.

Local run directory: `build/smi_ipl-real-q82knhf3` (ignored).
Bitstream SHA-256: `7b0ab4a43c3ec5a3f32c6eb8fa2b846f79c33936187410314d8f3b9db3b03eb9`.
