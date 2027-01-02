# Raspberry Pi 3B, Lumigus LI-XS6V20 V2.0 and SyncDongle

Proposed 16-bit SMI wiring using the [existing P401 assignments](wiring.md).
FPGA constraints and hardware verification are pending.

## Pi 40-pin header to Lumigus P401

With power off verify pin 1 on each board. Connect Pi physical pins 6 and 14
to verified ground contacts on the Lumigus 5V header (1 and 3 according to
schematic sheet 3, check continuity first). Power the boards independently
or from separate branches of one supply. Leave +5 V disconnected between boards.

| Signal | Pi physical | BCM GPIO | P401 pin | FPGA |
|---|---:|---:|---:|---|
| SD0 | 24 | 8 | 5 | P2 |
| SD1 | 21 | 9 | 6 | P1 |
| SD2 | 19 | 10 | 7 | P6 |
| SD3 | 23 | 11 | 8 | P5 |
| SD4 | 32 | 12 | 9 | P8 |
| SD5 | 33 | 13 | 10 | P7 |
| SD6 | 8 | 14 | 11 | P10 |
| SD7 | 10 | 15 | 12 | P9 |
| SD8 | 36 | 16 | 13 | P12 |
| SD9 | 11 | 17 | 14 | P11 |
| SD10 | 12 | 18 | 15 | P15 |
| SD11 | 35 | 19 | 16 | P14 |
| SD12 | 38 | 20 | 17 | P17 |
| SD13 | 40 | 21 | 18 | P16 |
| SD14 | 15 | 22 | 36 | P45 |
| SD15 | 16 | 23 | 37 | P48 |
| SA0 | 29 | 5 | 38 | P47 |
| SA1 | 7 | 4 | 39 | P51 |
| SA2 | 5 | 3 | 23 | P27 |
| SA3 | 3 | 2 | 24 | P26 |
| SA4 | 28 | 1 | 25 | P30 |
| SA5 | 27 | 0 | 26 | P29 |
| SOE_N | 31 | 6 | 27 | P33 |
| SWE_N | 26 | 7 | 28 | P32 |

Data is bidirectional. Address and active-low strobes go to the FPGA.
Leave P401 29 and 30 open for initial tests without external DMA requests.
Check for HAT ID, I2C, SPI and serial console conflicts before enabling SMI.
Verify the FPGA releases the data bus outside reads.

See the [Pi header](https://pinout.xyz/) and [GPIO alternate functions, section 6.2](https://datasheets.raspberrypi.com/bcm2835/bcm2835-peripherals.pdf).


Unused Pi physical pins for this cable are 1, 2, 4, 9, 13, 17, 18, 20, 22, 25, 30,
34, 37 and 39. Power the Pi via micro-USB and the Lumigus via its DC jack.

## SyncDongle U1 to Lumigus P401

Remove the Blue Pill. U1 numbers follow the SyncDongle schematic, not Pi
header numbering. Verify the PB12 end of the row by continuity to ground
(U1-1). Count along that row toward U1-20. Do not interleave rows.
Check the labels against the fitted board before applying power.

| U1 | Blue Pill | Socket signal | P401 | FPGA | Direction and path |
|---:|---|---|---:|---|---|
| 2 | PB13 | CMOS_CKIN | 22 | P23 | Into FPGA via R405/D518, external clock only |
| 3 | PB14 | CMOS_TD | 31 | P41 | From FPGA to DB25-3 |
| 4 | PB15 | CMOS_RD | 19 | P22 | Into FPGA via R404/D515 from DB25-2 |
| 5 | PA8 | CMOS_CKOUT | 32 | P40 | From FPGA through U2 and SW1 for bench clock |
| 12 | PB4 | CMOS_DTR | 21 | P24 | Into FPGA via R405/D517 from DB25-20 |
| 14 | PB6 | CMOS_DSR | 34 | P43 | From FPGA to DB25-6 via SW1 |
| 15 | PB7 | CMOS_CTS | 33 | P44 | From FPGA to DB25-5 via SW1 |
| 16 | PB8 | CMOS_RTS | 20 | P21 | Into FPGA via R404/D516 from DB25-4 |
| 17 | PB9 | CMOS_DCD | 35 | P46 | From FPGA to DB25-8 via SW1 |

For FPGA-generated timing leave U1-2 open. Verify SW1 routes CKOUT
to DB25-15 and -17 and connects the three modem outputs. Avoid connecting
two clock drivers. No SyncDongle signal goes directly to the Pi.

| Supply connection | Destination |
|---|---|
| U1-18 (5V) | Regulated +5 V supply branch |
| U1-19 (GND) | Supply return |
| U1-39 (GND) | Lumigus 5V header pin 5, verify ground first |

Join all supply returns. P401 has no ground. Leave U1-1, 6–11, 13,
20–38 and 40 unwired externally. U1-1 is grounded on the dongle.
Leave P401 1–4, 29–30 and 40–48 free. P402 is the SRAM bus.

### Direct cable checks

Reserve P401 19–22 for the four MAX208 receiver outputs. This cable uses
the fitted 47 Ω series arrays and BAV99 clamps without an added buffer.
The FPGA pads are 3.3 V. The resistors limit current but do not establish
a continuous 5 V rating. Before connecting the receiver lines, qualify
the clamp path with a current-limited source and the Lumigus powered.
Scope the FPGA side including overshoot, check the 3.3 V rail with all
active inputs high and measure each resistor drop (0.47 V means 10 mA).
Check voltage and current limits against [Spartan-6 DS162](https://docs.amd.com/api/khub/documents/5xGMdRIxMi0ioQ1azGBsvQ/content)
and the [MAX208 specifications](https://www.analog.com/media/en/technical-documentation/data-sheets/MAX200-MAX213.pdf).
Keep the receiver lines disconnected if limits cannot be confirmed.
Avoid driving an unpowered board.

[SyncDongle U1 and SW1](</Users/mattis_lind/Downloads/SyncDongleSchematic.pdf>)
· [Lumigus sheets 2, 3 and 5](</Users/mattis_lind/Downloads/LI-XS6V20_SCH.pdf>)
