# RTL remediation log

## Eight-session roadmap

Start with [the current handoff](../NEXT_AGENT.md) for the next task and
use the dated entries below to see what has been verified. The session
numbers describe the overall sequence.

| Session | Scope |
|---|---|
| 1 | Baseline, full-controller elaboration, directed tests and BSC correctness on the existing Type 2 scanner. |
| 2 | CCU interrupt arbitration, masks, pending causes, EXIT and resumption. Verify storage stalls, cycle steal and machine checks against IBM timing. |
| 3 | Type 2 channel adapter conformance. Verify command and status sequencing, control words, residuals, chaining, short transfers, Attention and recovery. |
| 4 | Complete CCU instruction encodings, operands, condition latches and CRC behavior. |
| 5 | IPL initiation and reset sequencing, diagnostic modes and original IBM diagnostics. |
| 6 | SDLC and scanner priorities, pending requests, ICW fields and scan limits. Retain the BSC regressions and schedule further terminal conformance with real equipment. |
| 7 | Four-line integration, operator panel, Spartan-6 synthesis, resource use and timing. |
| 8 | Independent conformance review against the IBM manuals, directed tests, diagnostics and system regressions. |

Use the October 1979 Principles of Operation as the primary reference
for the selected configuration. Cross-check the earlier editions and
the maintenance manuals in `requirements/`. Use the R5 and NCP replays
to check compatibility. For each confirmed defect, record the IBM page,
reproduce the failure, fix it, and rerun the applicable regressions.
Update this log and the current handoff with results and open work.

## Session 1 baseline, 2026-12-27

Target 3705-II, 18-bit addressing, 256 KiB (retain 64/128 tests), one CA2,
one Type 2 scanner, ultimately four selectable interfaces and original panel
on XC6SLX16-2 FTG256 at 25 MHz. Unmodified IBM programs only.

Base 62bfbb7c098be06e10fd3bd767a80775fbded5e1 plus untracked
rtl/{scanner,bsc_line,sdlc_line}.v and docs/rtl-review.md. Preserve the
seven dirty KiCad files (FPGA, IBM3705, PSU, buttons, lampdriver,
serialports schematics and IBM3705 symbol library). Local evidence in
build/remediate-k2WMBZSh includes original rtl and sim, pre log and suite
(run sh build/remediate-k2WMBZSh/suite from root, see also NEXT_AGENT).
Icarus 13.0, Verilator 5.054. Baseline make check passed including
legacy SYN and lost-phase assumptions. Full controller Icarus -g2012
failed with five errors on testing, mode and entering.
All seven RTL files matched ISE 14.7 controller-real-s808n5ky, 4358 LUT,
1261 registers, 22 RAM64M, 2 RAM64X1D, two RAMB8, 131 IOB, 11.207 ns
XST estimate. Historical MAP failed license validation.

## Review checklist

Numbers refer to the preserved review. References use one-based PDF pages,
GC30-3004-6 October 1979 unless specified. Confirmed deferred items are
source/manual comparisons, not new dynamic reproductions.

| Item | Status | Independent check |
|---|---|---|
|1|Verified|85–86, MLM II B-420. Old shift lacks fill count, publishes match and scanner excludes 4.|
|2|Verified preload|87,97, MLM II B-410. Both take PDF only. NCP OUT 46 = 003 is a one-bit prefix.|
|3|Verified BSC|81,95. Global completion gate blocks ICW changes while busy.|
|4|Verified synchronous leads|81,86–89,184. Wrong DTR, DSR gate, F completion and missing SCF3 clear. See transition notes.|
|5|Deferred|160, MLM II 9-490. CA2 default command goes to terminal FAILED including 00, special decode ignores enable.|
|6|Deferred|158–160. OUT_HI rejects short host count, OUT_SEND chains without testing left, CW1 rejects ordinary equal chained count. Recheck exact simultaneous stop ordering before design.|
|7|Deferred|158–159,204. CWAR increments past FFFC, no CA L1 or IN 56, rejects TIC, zero data count and most override combinations.|
|8|Deferred|53,61–62, MLM I p19. Universal io_ack and default zero for 38, special 43 flag, BAD trap instead of suppression and check flow.|
|9|Deferred|54–55,62,204. Bus lacks installed-size check and protection keys. Distinguish L5 and DMA protection from address checks.|
|10|Deferred|58–59,159. Only load enters copy, OUT 79 ignores 2000, CA 05 cannot signal restart.|
|CRC aliases|Deferred|51. EXEC bypasses IO crc_data write.|
|Cycle steal|Deferred|27. IPL masks CPU ack but winner/entry independent of steal. Check simultaneous retirement.|
|Scanner|Partial|84,90–98. Missing scan limits, priorities, 47, NRZI and SDLC D.|
|Physical|Deferred|controller ports confirm fixed pair, external clocks/storage, abstract channel, no panel. IPL has one damage address. See MLM I 7-240.|
|Elaboration|Verified|Full controller Icarus failed before declaration moves.|
|Coverage|Confirmed|Legacy bsc_tb and check.cpp encode divergences. Instruction coverage prose stale for implemented branches, defer with CCU tests.|

## Session 1 experiments

* Verified elaboration after declaration moves. make check-elaboration
  includes the full controller source list. Legacy Verilator lint clean.
* Before functional changes, compiled sim/scanner_tb.v with Icarus against
  the saved rtl/*.v, selecting scanner_tb then bsc_tb with sim/bsc_tb.v.
  Logs red and red-rx recorded 128 and 396 mismatches respectively,
  including cascading assertions after the first divergence. The two
  suites pass against the isolated replacement. See [IBM state table](type2-bsc.md).
* Archived legacy SDLC Attention check expected 20/20 residues. With
  the missing mark restored, the 20th frame had started but only 19
  residues were available at the old sample time (pu20). Both poll
  rates pass after offsetting the first external timer edge by 75000
  clocks, keeping the 2500000-clock period and full residue checks.
* Early corrected BSC run second-bsc-tso stopped after ten transmissions.
  At clock 50699900 the peer could start SYN before C finished. First
  service delivered 37, and NCP correctly rearmed hunt. Leave at least
  one bit time after RTS drop before peer data. No response bytes changed.

## Verification and decisions

Verified means directed simulation against the cited behavior. It does
not certify physical line timing. No core finding was rejected. Two
points required narrower interpretations. The skipped SDF can be a
single leading mark and SCF3 alone does not force L2 or PCF 2. B-080,
B-310, B-410 and B-420 were inspected as drawings. The same rules were
found in earlier PoO editions at the page pairs in the review, including
the CA command and CCU check rules. Revisit the CW termination races
with directed tests in the relevant later phase.

The original full suite in the [handoff archive](handoff-history.md#historical-starting-point-2026-12-25) passed before functional
replacement (pre). Verilator and Icarus pass with the revised sources.
The saved baseline also fails the expanded final tests (before-scanner.log
and before-bsc.log, including absent new outputs). The final make check
log is check-final. The only intentional trap in the instruction suite
is still the historical unsupported-opcode test, outside Phase 1.

|Defect|Old behavior reproduced|Change and passing test|
|---|---|---|
|1|First 32 serviced, C4 and D hunts missed, synthetic prefix accepted|BSC SDF tag and fill counter, check-bsc including 32 combinations, bad second, renewed phase and partial reset|
|2|No distinct serial prefix, service before tag|Real SDF shifts, PDF bit at tag service, check-scanner with 355/32, 1AA/AA and SDLC 1AA/7E, NCP 003 marks verified|
|3|Stale PDF, blocked service at L2|Separate storage progress, pending and owner. check-scanner delays entry, IN 40 and OUT 44, compares repeated wire bits and overwritten PDF, concurrent 020 and 023|
|4|DCD alone advanced monitor, premature F, missing modem status|Set Mode latches, check masks, C/D transitions. check-adapters and check-scanner include independent lead changes and re-enable|
|Additional|Repeated L2 IN 40 could clear a later slot once service during L2 was enabled|Release once per handler, snapshot retained through later OUTs and line updates. check-scanner also exercises last-bit versus OUT 45 collision.|

The post log covers the root suite through both ACT paths, idle,
display and LUs, including host-ncp-check, INITEST handoff, plan and
slice, missing scanner and outage. The after script records those
targets. With those dependencies split out, branches runs the terminal
Make recipes separately against prepared inputs. The independent
final-* logs used an isolated Verilator build with byte-identical sources.
Both timings reached the following boundaries from LOAD.

|Replay|Result|
|---|---|
|connected and delayed DSR|84339|
|SDLC Enter|84671|
|SDLC TSO|85345, 1756 bytes and 24 tags|
|BSC activation|0399A/84748|
|BSC poll|EOT, two polls, one return, 106 RR and 22 timers between polls (legacy 108 and 22)|
|BSC terminal|84862|
|BSC TSO|85710, 1929 bytes, 24 tags, INCWAR 5878 and zero control/residual|

BSC TSO release moved from 113862142/116321717 to 113937052/116396715
clocks with the timing changes. All 40 records per timing passed. Old
check_dual captures and the historical guest rtl-utb5zha8 against
bsc23-ahZCshZ9 were rechecked. No live guest, installation, credentials,
or IBM program changes. The live prompt remains historical evidence.

See [resources](resource-usage.md) for XST comparison. The current handoff starts with CCU
interrupt priority and resumption. Scanner and four-interface work
follow CCU and channel-adapter conformance. Retain the port-level
tests and the historical capture checker.

All six terminal Make recipes passed as well as the separate binary
runs. Poll log build/poll-IuuzHZj4 matches final-bsc-poll byte for byte.
XST 4525 LUTs, 1278 registers, 44 RAM64M, 6 RAM64X1D, one RAMB8,
11.609 ns estimated. NGDBUILD passed. **Blocked** at MAP 258 due to
licensing. No routed fit or timing evidence for these files.
