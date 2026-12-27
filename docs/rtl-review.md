# IBM 3705 RTL review

Reviewed the working tree at `62bfbb7`, including the three untracked scanner and line files. The Makefile needs all three. A checkout of that commit alone lacks them. The review assumes the proposed local 3705-II in PLAN.md with 18-bit addressing, one Type 2 channel adapter (CA2), one Type 2 communications scanner and four lines. Alternate machine models and optional adapters are outside the findings.

I used the extracted text of the six local PDFs. Page references are one-based PDF pages, including front matter. The three columns below refer to GC30-3004 editions from June 1976, May 1979 and October 1979. Individual references below use the October edition. MLM denotes SY27-0107-6 in requirements. This is a targeted functional review. It does not certify every encoding, diagnostic, electrical interface or timing limit.

| Rule checked across editions | -4 | -5 | -6 |
|---|---:|---:|---:|
| OUT also loads CRC data | 48 | 53 | 51 |
| Unrecognized register, including IN 38 | 57 | 63 | 61 |
| Invalid opcode and addressing checks | 58 | 64 | 62 |
| Character overrun and underrun | 78 | 83 | 81 |
| Monitor DSR and acquire BSC phase | 83 | 88 | 86 |
| First character in SDF, second in PDF | 84 | 89 | 87 |
| Level 2 priority register release | 87–88 | 92–93 | 90–91 |
| CA control word address limit | 155 | 160 | 158 |
| Short Read, Test I/O and nonstandard commands | 156 | 162 | 160 |

## High priority defects

1. **The scanner interrupts one character early on BSC receive.** `rtl/bsc_line.v:25–40` publishes the first EBCDIC SYN as data. `rtl/scanner.v:63–66,113–123` raises service and sets the interlock. With LCD C, PCF 5 and a single 32 hex byte, simulation produced service 1 and SCF/PDF 4032. The scanner should enter PCF 7 silently and deliver the following byte for software to verify as the second SYN. PCF 4 should also hunt, but is excluded. Resetting the shift register to zero also lets seven bits 1,0,0,1,1,0,0 in arrival order match 32 using a synthetic leading zero. Test both hunt states, partial input and a non-SYN second byte. See pp. 86–87 and MLM vol. 2 pp. 100, 147–149.

2. **Transmit initialization drops the first character on both lines.** `rtl/scanner.v:43–53,72–89,101–102` stores the serial data field (SDF) but feeds only the parallel data field (PDF) to either transmitter. With SDF 355 hex, PDF 32 and LCD/PCF C8, simulation loaded 32 first, skipping the initial pad. SDLC likewise loses a preloaded opening character. Test the actual wire bits from CTS onward with different SDF and PDF values and verify the service point when PDF transfers to SDF. See pp. 87 and 97.

3. **Late service can silently lose data or leave the wire idle.** `rtl/scanner.v:64–69,122–131` blocks all completions during active L2, while a request is pending, or while the line interlock is set. The hardware should continue processing bits. An overrun replaces the old PDF, sets SCF bit 2 and clears bit 1. An underrun repeats the character. Instead `rtl/bsc_line.v:37–40` preserves the old pending byte and loses phase, and `rtl/sdlc_line.v:30–33` idles when empty. SDLC can also report error and interlock together for overwritten data. Delay IN 40 and OUT 44 separately while sending three distinct characters on one line and traffic on the other. See pp. 81, 90–91, 95 and MLM vol. 2 pp. 108, 137–138, vol. 3 p. 113.

4. **Modem control tests the wrong signals.** `rtl/scanner.v:35–40,64–84,125–131` forces DTR on for PCF 1 regardless of SDF bit 4. PCF 2 requires carrier, so DSR high with DCD low can wait indefinitely and DCD alone can generate service. PCF F completes before DSR and DCD drop. PCF 4 and 5 share one DSR-loss transition even though only 5 should signal a modem check. SCF bit 3 is never set, including on loss of CTS during PCF 9. OUT 44 cannot clear it either. Test each lead independently and check SCF, PCF and L2. See pp. 81, 86, 88–89, 97, 184.

5. **Test I/O wedges CA2 until LOAD.** `rtl/ca2.v:47,139–158,216–218` accepts command 00 when idle, then enters FAILED. Simulation showed error 1, ready 0 and no response. Even adapter reset requires IDLE. A free adapter should return zero status with no interrupt and accept the next command. Unknown commands also enter FAILED, while four hardcoded commands bypass the nonstandard-command enable. Implement the OUT 56 enable/reset controls and command rejection with observable sense. See p. 160.

6. **Valid short Reads fail before the first byte.** `rtl/ca2.v:192–214` rejects a host count smaller than the Out control word count. For example, Read count 1 with Out count 2 should transfer one byte and handle channel stop with one byte residual. At exact exhaustion on a chained Out without Stop, the FSM can fetch the next control word with zero host bytes left. Also test ordinary Write with a chained In whose count exactly equals the host count, explicitly rejected at lines 174–177. Check status and L3 ordering independently of the host bridge's combined status representation. See pp. 158–160.

7. **CA control word checks cannot reach L1.** `rtl/ca2.v:56–58,65–84,165–178,193–201` permits control word fetches above 64 KiB and has no IN 56 check register. Chaining from FFFC to 10000 hex must signal invalid CWAR, even on a 256 KiB machine. Data addresses may exceed 64 KiB. Zero-count data words enter FAILED instead of reporting invalid format. Legal transfer-in-channel words and most zero-count override cases also enter FAILED. `rtl/ipl.v:71–72` only connects the scanner to external L1. Test invalid CWAR, invalid format, a valid TIC and recovery through OUT 57. See pp. 158–159, 204.

8. **Unrecognized I/O and invalid instructions bypass architected checks.** `rtl/ipl.v:74,95–114` acknowledges every external request. In simulation IN 38 retired with zero and no I/O check. The special OUT 43 value 4206 only sets a separate diagnostic flag. `rtl/ccu.v:302–315,379` sends invalid opcode 0000 to a permanent BAD state, reproduced with preload. Levels 2–5 need an L1 request, with instruction suppression and the appropriate lagging address. L1 requires the program-check indication and CCU check handling. Test IN 38 at L3 and invalid opcodes at L1 and L3, reading 74, 7D and 7E. See pp. 53, 61–62 and MLM vol. 1 pp. 19, 28, 173.

9. **Storage size does not constrain accesses.** `rtl/ca2.v:79` reports STORAGE_KIB, but `rtl/ipl.v:32–65` forwards CPU and DMA addresses without limits or a memory error input. At 64 KiB, access to 10000 hex must be suppressed, including DMA via an otherwise legal low control word. An external memory that truncates the address could corrupt low storage. Protection keys, OUT 73 and fetch/store key comparisons are also absent. Test the first uninstalled halfword for fetch, store and DMA, with the respective check registers and no bus write. See pp. 54–55, 62, 204.

10. **Program and channel initiated reloads cannot restart the CCU.** `rtl/ccu.v:140–148,359–367` starts the ROS copy only on load and ignores OUT 79 byte 0 bit 2. `rtl/ca2.v:148` raises L3 for Write IPL but has no restart path to the running CCU. Test OUT 79 with 2000 hex and a fresh Write IPL after successful initialization in PROCESS mode. Verify phase 1 reset, ROS copy, and bootstrap entry separately from the already-tested power-up path. See pp. 58–59, 159.

## Other defects and coverage gaps

- **CRC data stays stale on register aliases.** At `rtl/ccu.v:95–101,302–313`, OUT to 00–1F completes in EXEC and never reaches the CRC capture in IO. Preload instructions 81A5, 0124 copied A5 to R2 but left CRC data 00 in simulation. Capture the source byte on every completed privileged OUT. Compare IN 7B and 7C after alias and external outputs with the same LH seed. See pp. 51, 57.
- **Cycle steal and interrupt arbitration disagree.** `rtl/ipl.v:32–37,71–76` can grant DMA on the same edge that `rtl/ccu.v:58–64,149–164` enters a new level. The fetch waits but the level and scanner snapshot can already change. Hold DMA acknowledgement low across an interrupt and verify entry only after the steal. See p. 27.
- **Scanner registers and priorities are incomplete.** `rtl/scanner.v:22–28,105–116,155–163` has 34 bits per interface, a single service owner and a fixed rotation. It omits programmable scan limits, IN/OUT 47, service priority and pending fields, and OUT 46 NRZI control. PCF D cannot send continuous SDLC flags. See pp. 90–95, 98 and MLM vol. 3 p. 113.
- **The physical target remains incomplete.** `rtl/controller.v:1–14` exposes two fixed lines, external bit enables, an abstract host stream and external storage. Four selectable interfaces, panel display and operator controls, and a complete machine-check path are absent. The single damaged-address model in `rtl/ipl.v:38–65` cannot represent two independently damaged words. See MLM vol. 1 panel and storage sections, including 7-240.
- **Full-controller Icarus elaboration fails.** Icarus 13.0 rejects the references to testing before declaration at `rtl/ccu.v:48–50` and mode and entering at `rtl/ca2.v:39–46`. Move the declarations before use and add a full-top elaboration check.

## Verification and recommended order

`make check` passed. The baseline intentionally accepts some divergent behavior. In particular, `sim/bsc_tb.v:29–34` consumes the first SYN and expects loss of phase on overrun, and `sim/check.cpp:235` expects a fault trap. Keep the existing replay results as compatibility evidence and add IBM-based tests at the scanner and controller boundaries before changing these expectations.

The separate Verilator probes used preload with immediate acknowledgements for the CCU, OUT 57 value 0100 followed by command 00 for CA2, and an initialized interface 023 with DTR, DSR, DCD and CTS high and over 64 clocks between receive bits. The scanner probes seeded internal state directly to isolate the line behavior. The full-top portability check was `iverilog -g2012 -s controller -o build/review/top rtl/*.v`. No physical line, host session or FPGA timing run was performed for this review.

Start with wire-level BSC framing and independent scanner servicing, then CA2 completion and L1 error delivery. Retain the successful NCP runs as regressions throughout. Update the stale instruction coverage discussion in docs/instruction-set.md after adding direct instruction tests. It still lists BCT, LA, BAL and EXIT as trapping even though the current decoder handles them.
