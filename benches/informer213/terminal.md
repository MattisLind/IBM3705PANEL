# From N16A ACTIVE to a real 3270 screen

**Bench status, 2027-01-02.** The host can load and activate NCP on
the physical FPGA. The next measurable result is a valid SDLC reply
from a real controller on line 020. The end test is a real keyboard
action reaching MVS and a new screen coming back to the display.

```text
Pi 3                         Lumigus XC6SLX9 + SRAM
Hercules / MVS / VTAM  0660  <-- SMI -->  CA2 / CCU / N16A / scanner 020
                                                         |
                                              FPGA modem and clock logic
                                                         |
                                              SyncDongle (Blue Pill out)
                                                         |
                                              synchronous RS-232 / DB25
                                                         |
                                    Informer 213 in remote SDLC mode
                                     or remote IBM 3174 -- coax -- 3178
```

## What has been demonstrated

| Stage | Evidence | Remaining work |
| --- | --- | --- |
| Pi to physical 3705 | [Hardware run](README.md#physical-run-on-2027-01-02) passed the 14-byte smoke test, then 264-byte Write IPL, 158 ordinary Writes, final status 8C, IST270I and IST093I N16A ACTIVE. Ten post-load Reads completed. | Repeat with serial logic enabled. The 72% LUT figure applies to the idle-line build. |
| NCP to scanner | Both L16A20 and L16A23 reported IST631I. [smi_ipl.v](smi_ipl.v) ties modem inputs low and supplies no bit ticks. TX and modem outputs are unused and synthesis can remove logic. | Expose 020 and retest fit, timing and IPL. Keep 023 idle for this experiment. |
| SDLC through a simulated controller | [Live station runs](../../docs/hercules.md#live-station-branches-2026-12-25) reached link contact, PU and LU activation. The [TSO reference](../../docs/hercules.md#sdlc-tso-reference-2026-12-25) reached the user ID prompt. | Verify actual voltages, clock phase, turnaround, framing and station configuration. No real display or keyboard participated in the FPGA run. |

## Choose the endpoint before building the cable

Start with the Informer 213 if its installed options support synchronous
SDLC/SNA. Record its setup screens. For IBM equipment identify the exact
controller model, installed communications adapter, cable and customization
disk. A remote SDLC-capable 3174 or 3274 provides the upstream serial
interface. The 3178 attaches to a compatible downstream display port on
the controller by coax. A local channel-attached 3272 cannot serve as the
remote serial endpoint. Check the [IBM 3270 attachment overview](https://bitsavers.org/pdf/ibm/3270/GA27-2739-22_3270_Information_Display_System_Introduction_Oct88.pdf#page=106)
and [3174 model list](https://bitsavers.computerhistory.org/pdf/ibm/3174/GA27-3850-0_3174_Establishment_Controller_Introduction_Apr89.pdf#page=52).
For a BSC-only controller use a separate [line 023 investigation](../../docs/type2-bsc.md).

Record the line rate, NRZ or NRZI, clock source, half-duplex behavior,
station address and display port to LU mapping. The N16A reference
uses hex C1 and LU addresses 2 and 3. Start with one display on LU 2.
Verify the actual terminal settings before assuming these match.

## Bring-up sequence

1. **Qualify the adapter with the terminal disconnected.** Follow the
   [Pi 3 wire list and electrical checks](pi3-wiring.md#syncdongle-u1-to-lumigus-p401).
   Remove the Blue Pill for direct FPGA operation. Verify U1 orientation,
   supplies, common return and SW1 by continuity. Keep MAX208 receiver
   outputs disconnected until the input levels and clamp current are
   qualified. Use suitable level translation if the limits cannot be
   demonstrated. For bench clocking leave CKIN open and verify one clock
   source drives DB25 pins 15 and 17. The USB firmware path in PLAN.md
   is an optional comparison with different wiring.

2. **Add an SDLC bench top and constraints.** Preserve the working
   [IPL test](README.md#fpga-write-ipl-and-n16a). Connect the 020 ports of
   [ipl.v](../../rtl/ipl.v) to a DCE interface. Use the existing
   [scanner](../../rtl/scanner.v) and [SDLC engines](../../rtl/sdlc_line.v).
   Generate a selectable clock and single-cycle TX and RX enables from
   the core clock. Synchronize asynchronous inputs, measure when data
   changes and sample away from transitions. Check idle mark, encoding
   and polarity through the transceivers. Keep the clock running through
   turnaround. Add counters for TX/RX bits, flags, aborts and invalid
   frames, plus a readable snapshot of both sets of modem leads.

   | FPGA pins | Terminal-facing function |
   | --- | --- |
   | P41, P40 | Data to terminal and synchronous clock |
   | P44, P43, P46 | CTS, DSR and DCD presented to terminal |
   | P22, P21, P24 | Data, RTS and DTR received from terminal |
   | P23 | Optional external clock, unused with bench clock |

   Model the two DTEs separately. Scanner RTS requests a local transmit
   grant. Terminal RTS requests the opposite direction. Define when each
   side sees CTS, carrier and readiness, including DTR loss. Prevent
   simultaneous grants. The RTL resets its receiver during local RTS and
   requires DSR and DCD to receive. Test that release leaves enough time
   for the first flag of the reply.

3. **Prove the wire format before relying on VTAM.** Simulate a peer
   that responds after RTS drops. Test delayed CTS, bad FCS and retry.
   Check bit stuffing, bit order and FCS independently. R5's fixed
   `47 0F` trailer is a transport convention, as shown in the
   [station trace](../../docs/hercules.md#sdlc-station-experiments-2026-12-25).
   Rebuild and check both clock constraints and resource use. Exercise
   a test pattern through the transceivers with a loopback fixture or
   analyzer. A simple TX to RX jumper cannot test reception during RTS.
   Capture data, clocks and handshake edges in both directions.

4. **Activate one line and one station.** Repeat the physical IPL.
   [start.rc](start.rc) currently stops issuing commands after N16A.
   Extend the Pi harness to issue the following commands as each preceding
   resource becomes active, skipping resources already active. Use the
   console log for sequencing. [live.py](../../scripts/host/live.py)
   provides examples. Remove its dependency on both links for this test.
   Keep the guest and bridge running for the operator session and account
   for the bridge's 180-second inactivity timeout.

   | Hercules command | Check before continuing |
   | --- | --- |
   | `/v net,act,id=N16A` | IST270I followed by IST093I N16A ACTIVE |
   | `/v net,act,id=L16A20` | L16A20 ACTIVE. An idle 023 may still fail. |
   | `/v net,act,id=P16A20A` | Capture SNRM `C1 93`, UA `C1 73`, RR polls, ACTPU and IST093I P16A20A |
   | `/v net,act,id=T16A20A1` | ACTLU succeeds and IST093I names T16A20A1 |

   If there is no SNRM, inspect line activation, scanner DTR/RTS, CTS
   and TX ticks. For SNRM without UA check the station address, clock,
   encoding, FCS and terminal RTS/CTS. For UA visible only on the cable
   inspect RX sampling, DCD and turnaround. If contact succeeds but
   ACTLU fails, compare LU mapping and device configuration with N16A.

5. **Prove interaction.** Verify a VTAM screen on the real display.
   Press Enter and correlate the inbound AID with a host Read and the
   next outbound screen. Follow the TSO reference to
   `IKJ56700A ENTER USERID -` and stop before credentials. Save the
   endpoint configuration, bitstream hash, console.log, wire and a
   timestamped line capture. Repeat after a disconnect and reactivation,
   then try the second controller with its own recorded settings.
