# Informer 213 bench wiring

For the Raspberry Pi 3B use the [SMI wire list](pi3-wiring.md).

Proposed LI-XS6V20 V2.0 P401 assignments for the Pico 2 W and the
SyncDongle with its Blue Pill removed. P401 pins 1–3 are reserved for the
SRAM smoke image. P402 exposes the onboard SRAM bus. The parallel host
and serial bench images still need matching FPGA constraints.

| Signal | Wire at Pico or SyncDongle | P401 pin | FPGA pin | Direction or connection |
|---|---|---:|---|---|
| D0 | Pico pin 1 (GP0) | 5 | P2 | Bidirectional |
| D1 | Pico pin 2 (GP1) | 6 | P1 | Bidirectional |
| D2 | Pico pin 4 (GP2) | 7 | P6 | Bidirectional |
| D3 | Pico pin 5 (GP3) | 8 | P5 | Bidirectional |
| D4 | Pico pin 6 (GP4) | 9 | P8 | Bidirectional |
| D5 | Pico pin 7 (GP5) | 10 | P7 | Bidirectional |
| D6 | Pico pin 9 (GP6) | 11 | P10 | Bidirectional |
| D7 | Pico pin 10 (GP7) | 12 | P9 | Bidirectional |
| D8 | Pico pin 11 (GP8) | 13 | P12 | Bidirectional |
| D9 | Pico pin 12 (GP9) | 14 | P11 | Bidirectional |
| D10 | Pico pin 14 (GP10) | 15 | P15 | Bidirectional |
| D11 | Pico pin 15 (GP11) | 16 | P14 | Bidirectional |
| D12 | Pico pin 16 (GP12) | 17 | P17 | Bidirectional |
| D13 | Pico pin 17 (GP13) | 18 | P16 | Bidirectional |
| D14 | Pico pin 19 (GP14) | 36 | P45 | Bidirectional |
| D15 | Pico pin 20 (GP15) | 37 | P48 | Bidirectional |
| A0 | Pico pin 21 (GP16) | 38 | P47 | To FPGA |
| A1 | Pico pin 22 (GP17) | 39 | P51 | To FPGA |
| A2 | Pico pin 24 (GP18) | 23 | P27 | To FPGA |
| A3 | Pico pin 25 (GP19) | 24 | P26 | To FPGA |
| A4 | Pico pin 26 (GP20) | 25 | P30 | To FPGA |
| A5 | Pico pin 27 (GP21) | 26 | P29 | To FPGA |
| Read strobe | Pico pin 32 (GP27) | 27 | P33 | To FPGA |
| Write strobe | Pico pin 34 (GP28) | 28 | P32 | To FPGA |
| Read DMA request | Pico pin 29 (GP22) | 29 | P35 | From FPGA |
| Write DMA request | Pico pin 31 (GP26) | 30 | P34 | From FPGA |
| TX data | SyncDongle U1 pin 3 (PB14, CMOS_TD) | 31 | P41 | From FPGA, DB25 pin 3 |
| Clock out | SyncDongle U1 pin 5 (PA8, CMOS_CKOUT) | 32 | P40 | From FPGA if bench supplies clock |
| Informer CTS | SyncDongle U1 pin 15 (PB7, CMOS_CTS) | 33 | P44 | From FPGA, DB25 pin 5 via SW1 |
| Informer DSR | SyncDongle U1 pin 14 (PB6, CMOS_DSR) | 34 | P43 | From FPGA, DB25 pin 6 via SW1 |
| Informer DCD | SyncDongle U1 pin 17 (PB9, CMOS_DCD) | 35 | P46 | From FPGA, DB25 pin 8 via SW1 |
| RX data | SyncDongle U1 pin 4 (PB15, CMOS_RD) | 19 | P22 | To FPGA via R404/D515, DB25 pin 2 |
| Informer RTS | SyncDongle U1 pin 16 (PB8, CMOS_RTS) | 20 | P21 | To FPGA via R404/D516, DB25 pin 4 |
| Informer DTR | SyncDongle U1 pin 12 (PB4, CMOS_DTR) | 21 | P24 | To FPGA via R405/D517, DB25 pin 20 |
| External clock in | SyncDongle U1 pin 2 (PB13, CMOS_CKIN) | 22 | P23 | To FPGA via R405/D518, if used |
| Ground | Pico GND and SyncDongle U1 pin 19 or 39 | — | — | Connect both to verified FPGA-board GND |
| SyncDongle power | SyncDongle U1 pin 18 (+5 V) | — | — | Feed from a separate regulated 5 V supply |

## Power and first checks

- **Use the onboard clamp network for the four MAX208 receiver outputs.**
  U2 and U3 run from +5 V. P401 pins 19–22 use bank 3 and the
  R404/R405 and BAV99 D515–D518 network shown on sheet 5.
  Configure the FPGA pads as LVCMOS33. The fitted arrays are 47 Ω
  and visual inspection confirms the series path on the bench board.
  That confirms the wiring topology. With the FPGA powered, scope the
  FPGA side of the resistors and check the clamped level and overshoot
  against DS162. Check the 3.3 V rail with all connected receiver
  outputs high, since the clamps can inject current into that rail.
  A 1 V drop across 47 Ω is about 21 mA. Measure the actual drop across
  each resistor to estimate current. Qualify the direct hookup against
  those measurements before exercising the link.
  The outbound 3.3 V FPGA signals meet the MAX208's 2.0 V
  transmitter-input high threshold while both boards are powered.
  [MAX208 datasheet](https://www.analog.com/media/en/technical-documentation/data-sheets/MAX200-MAX213.pdf)
  · [Spartan-6 DS162](https://docs.amd.com/api/khub/documents/5xGMdRIxMi0ioQ1azGBsvQ/content)
- Power the Pico over USB, the FPGA from its board supply, and the
  SyncDongle from its 5 V supply. Join grounds and keep the supply
  rails separate. P401 has no dedicated ground. The Pico bus is 3.3 V
  logic. All 26 exposed Pico GPIOs are assigned. USB and SWD remain
  available.
- With power off, verify P401 pin 1 orientation and match the SyncDongle
  U1 numbers to Blue Pill pin labels by continuity. The SyncDongle
  schematic and older bridge notes differ on some modem leads. Use the
  schematic and continuity on the fitted board.
- Keep the data bus high-impedance at reset. The Pico drives it for
  writes and the FPGA for reads, with both drivers disabled during
  turnaround. Check known reads and echoed writes with 00FF, FF00,
  55AA and AA55 at slow strobe timing before starting replay.
- For a bench-generated clock, drive PA8 and verify the SW1 path to
  the required DB25 clock inputs with continuity and a scope. Use PB13
  only when measuring or receiving an external clock. The SyncDongle
  is on the modem side. Keep its Informer RTS/DTR inputs and
  CTS/DSR/DCD outputs distinct from the scanner's own modem leads.

[LI-XS6V20 schematic, sheets 2 and 5](</Users/mattis_lind/Downloads/LI-XS6V20_SCH.pdf>)
· [SyncDongle schematic](</Users/mattis_lind/Downloads/SyncDongleSchematic.pdf>)
· [Pico 2 W pinout](https://pip-assets.raspberrypi.com/categories/1088-raspberry-pi-pico-2-w/documents/RP-008305-DS-1-pico-2-w-pinout.pdf?disposition=inline#page=1)
