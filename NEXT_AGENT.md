# IBM 3705 — pre-NCP adapter diagnostics and activation

## Start here, 2026-12-24

**N16A activation passed with both links down.** Preserve build/line23, build/peer11, build/read6,
all build/x403 evidence, build/service, build/wrap26, build/diagnostics,
every rtl-* guest and every routed build. Read Preserve the lab below.
Work in a fresh ignored directory. Skip diagnostic media searches.
Steps 1–6 passed for installed YES. Step 7 reached IST093I from
uninterrupted NO LOAD. Earlier boundaries below are historical.

### Current evidence

Live RTL remains at Read 10, N16A ACTIVE with both links down.
Preserve rtl-dx92cqu8 and rtl-otl72qwb. See [live evidence](docs/hercules.md#live-n16a-activation-with-idle-lines-2026-12-24).
Run make replay-activate, replay-peer and replay-line23. The first
two preserve the disconnected boundary and line 20 retry through
Read 11 at 1329171/3742384. Only R5 demonstrated live L16A20 ACTIVE.

[Read 12 through capture end](docs/verification.md#line-23-adapter-check-and-capture-end-2026-12-24)
passes with an explicit scanner outage after Read 11. Keep
scanner_run high in normal operation. The last Attention at 84450
passes at 1402015/3913093, 785 post-load bytes and ten tags.
A139 short terminal 09 clears zero override before the stop IRQ.
Full before/after checks and lint passed in build/line23/pre and
final. The single integrated block RAM route controller-real-zb_1my2o
used 1271 slices, 18.014 ns and zero timing errors. Docker access
failed before synthesis, so the Docker stage resumed on the same
snapshot. See build/line23/route and audit.

### Next investigation

The normal scanner still diverges. With no carrier on 23, L2
03742 replaces E8 at 058B5 with F4 at 1332286. L3 04250 reports
06F4 and suffix 671 fails at 1368985. With carrier and DSR, suffix
635 already differs. See build/line23/controls and the
[R5 limits](docs/hercules.md#line-23-retry-and-end-of-capture).
R5's scanner trace is empty. Determine why Set Mode service failed
to replace E8 before the enable timeout. Compare shared scanner
ownership, PCF transitions on 20 and 23, svc_req_L2, IN 40, masks,
modem leads and timer delivery in a bounded isolated R5 reproduction.
Keep load release as the CPU comparison cutoff. Never drive RTL
from a scratch trace. No host command follows 84450 in the capture.
Keep X602 and X627 deferred.

### Completion checks

Run the [full regression list](#regression-and-measurement-requirements-for-all-seven-steps)
before and after changes, plus

    make check-ca2 check-adapters check-initest-handoff check-initest-slice check-initest-plan replay-activate replay-peer replay-line23

After RTL changes run `make resources` once for the integrated block RAM ROS.
Compare staged sources and record MAP and timing results. Keep the
[YES handoff](docs/verification.md#extended-yes-from-load) and
[live evidence](docs/hercules.md#live-yes-handoff-and-no-assignment)
as independent references. YES rtl-ocy9fdlq delivered the matching
376-byte payload. NO rtl-5z4pkdos reached offset 83961. Update PLAN.md,
docs and this handoff with results and the first remaining failure.

## Original implementation brief

Work autonomously through all seven steps, including implementation,
debugging, verification, routed measurements and documentation. Use the
original IBM diagnostic as the principal CCU acceptance test. Start at
the first Write IRQ and continue past each verified milestone. If a
dependency blocks a step, record the first divergence and continue any
independent work. Keep command 31 for step 7 after the full YES pass.

Read [IBM diagnostic findings](docs/diagnostics.md), the
[local library](build/diagnostics/README.md), [live evidence](docs/hercules.md#yes-continuation),
[replay](docs/verification.md#yes-continuation), the validity timing
and INITEST branches. Read the lab safeguards and regression requirements
below before making changes. Use the existing Verilog RTL and Verilator
C++ bench.

## Implementation sequence

1. **Service the first INITEST=YES Write.** Run
   `make replay-initest-next check-validity` first. Preserve the eight
   polls, chained 03 and Write IRQ as separate regression stops.
   Hercules reported CSW 0C00 residual 0000 after 03. The live capture
   ends with the 01 count 0200 payload. Replay writes 00700–008FF
   through CW 8800/0700 and asserts IRQ at 5337 fast or 12100 delayed.
   Extend replay from uninterrupted LOAD through IN 77, interrupt
   service, status and release. Check I/O order, registers, flags,
   memory, INCWAR and residual. No reply for this Write is established
   yet. Never use the R5 0D retry as a continuation of 0C.

2. **Recover the complete load sequence.** Extend the bounded YES
   bridge after offline verification. Alternate fresh live captures
   with deterministic fast and delayed replays. Log both bus directions,
   tags, CCWs, chaining, status, releases and guest CSWs. Correlate each
   payload with SSPLIB records, CW addresses and final memory. Establish
   how D and E are used, any relocation, the diagnostic entry PC and
   the complete initial state. The first 512 bytes match two regions
   of D. Never load a whole MVS member as a controller image.

3. **Detect and classify diagnostic stops.** Implement OUT 70 behavior
   including bypass, hard stop and restart/reset semantics from IBM
   evidence. Capture the first stop before START, including level, group,
   saved IAR, stop PC, instruction, registers, C/Z, displays, external
   registers and relevant memory. Separate loader errors, programmed
   stops, CCU checks and timeouts. Expand [the index](docs/initial-test.csv)
   from D99-3705D-06 chapter 4 and Appendix C. Verify the eight candidate
   addresses dynamically. Automatically report the matching routine,
   expected and actual state, manual page or an explicit unknown result.

4. **Pass Initial Test at level 1.** Compare deterministic retirements
   and state against independent IBM expectations and, where supported,
   instrumented R5 in a scratch copy. Investigate disagreements with the
   manuals, especially where R5 already diverges. Fix the first failure,
   add a regression and repeat until the original program completes its
   level-1 checks and attempts the transition to level 2. Record positive
   completion evidence. A polling loop or absence of stops is insufficient.

5. **Implement levels 2–5 and interrupts.** Follow the diagnostic through
   each transition. Implement register group selection and sharing,
   per-group state, priority, masks, pending and entered requests,
   preemption and return as required. Check IAR, C/Z, register retention
   and interrupt ordering at every transition. Add public tests for
   simultaneous requests, masking, reset and restart.

6. **Pass the complete extended-storage Initial Test.** Exercise the
   256 KiB target, including 18-bit addressing, boundary crossing,
   maximum-address reporting and wrap. Retain 64/128 KiB regressions
   where supported. Verify all five levels, storage checks, return to
   level 1 and actual handoff to control-program loading on uninterrupted
   YES runs. Confirm with fast and delayed replay and a fresh isolated
   live guest. Record test selection, coverage and completion evidence
   separately from any isolated preload experiments.

7. **Resume normal NCP activation.** Use the preserved INITEST=NO
   baseline and the detailed channel assignment procedure below.
   Continue through 31 and 09 count 0016, then follow activation toward
   IST093I for N16A. Verify the console sequence and report the last
   confirmed boundary separately for RTL and software R5.

Keep guest retry policy and exact QH005/CU010 priorities as follow-ups
unless required to resolve a demonstrated failure.

## Preserve the lab

- Preserve build/diagnostics in full, including the PDFs, extracted
  modules, searchable text and manifests. Preserve build/validity-v2,
  build/host/rtl-jsi7du7k and build/host/rtl-q460j4iv in full.
- The workspace includes untracked project files and unrelated KiCad
  edits. Never clean or reset it. Preserve all reference captures,
  build/host/ncp including its disks and setup evidence, build/host/smoke,
  original TK4− disks, previous disposable runs, baseline ISE reports and
  the pinned build/r5 checkout. Use fresh ignored build/ directories for
  experiments. Keep credentials, raw captures, dumps, proprietary bytes
  and generated software traces there and out of version control.
- Never run installation jobs, make host-check or make host-ncp-start.
  Never mount reference profiles or original disks in a container.
  Check docker ps for a stopped reference guest before copying. Use
  scripts/host/live.py with a fresh disposable disk copy, network none,
  loopback 37051, bus then tag, device 0660 and existing Sense pacing.
  Run deterministic replay successfully before any live test.

- Preserve all of build/initest, especially ncp (cached control),
  yes (missing DD during activation, NET DD added before shutdown) and test (real diagnostic). Read only the first
  4096 bytes of test/r5.log. A repeated SIMH prompt fills the rest.
  Use blocking stdin and bounded output for any later SIMH run.
  The existing live-load bridge targets the NO profile. No guest or
  ISE rebuild is required for offline disassembly.

## Regression and measurement requirements for all seven steps

Keep acceptance runs on unmodified software from LOAD. Use trace data
only for comparison. Restrict any preload to isolated development tests.
Use bounded timeouts, negative cases and reset/reboot checks. Keep
synchronous ROS, IBM cycle timing, lane selection and stable stalls.
Run `make resources` once for the integrated block RAM ROS after RTL changes.
Record resource use and timing alongside the existing reports.

- Read PLAN.md, all docs/*.md, Makefile, rtl/, sim/,
  scripts/host/{replay,live,packets,initest,initest_live,initest_next}.py and scripts/ise.{py,sh}.
  Run before and after the changes, retaining all targets and assertions

      make check replay-smoke replay-ncp host-ncp-check replay-break replay-write replay-write2 replay-write3 replay-load
      make replay-diagnostic replay-initest-next check-validity
      verilator --lint-only rtl/ipl.v rtl/ccu.v rtl/ca2.v

  Keep make check independent of private MVS data. Give clear errors
  for missing prerequisites.

## Step 7 — normal NCP activation with INITEST=NO

### Verified normal-load boundary

Read docs/verification.md sections on full N16A load and startup
validation. Keep make replay-diagnostic and make live-diagnostic.
PCCU INITEST=NO excludes a claim about the optional initialization
test. The separate CXFINIT/CXFPRIOR CSB1 enable check passes on the
one-block model. The absence test sets CSB1BAD and reboots. Keep the
csb1_present strap high in normal operation. Scanner data handling,
utility checks outside this probe and interrupt arbitration are partial.

The live console is build/host/rtl-pm9ssyzy/console.log. Logs and
regressions are in build/startdiag. Preserve all controller-* and
ccu-* reports. Run make resources once for the integrated block RAM ROS
after RTL changes. See docs/resource-usage.md for the wrapper and
constraints. The CCU-only target is make resources-ccu.

The original 82 synchronized comparisons and 468,914 scheduled
retirements have different provenance. The generated CPU fixes the
stale LOR selector. sim/load_hooks.h stops at release. One LOAD
delivers 81,156 bytes to 80,888 DMA addresses. 80,512 bytes match
after relocation. LR 1FF0E reaches 13728. After 13,040 NCP instructions
through release, OUT 54 (074CE) and OUT 57 (074D4) produce 8C.
Hercules reports IST270I. The first 31 header at bus offset 83766
is checked before acceptance at 1217091 fast/live and 3471006 delayed.
At this earlier boundary only software R5 had demonstrated IST093I.

### Channel assignment and activation

1. Determine 31 semantics from the pinned Hercules device and R5 CA
   sources, trace_A.log, both TCP directions via streams_for, tag
   traffic and the NCP assembler listing. Establish status and release
   ordering, command chaining and how NCP prepares INCWAR 5850.
   Identify the actual interrupt level, group, mask and register changes.
2. Keep the current load and diagnostic stops. Add a separate replay
   continuation from an uninterrupted LOAD through 31 and the following
   09 count 0016, its complete transfer, status, release and next
   observed command. Extend the independent schedule only as justified.
   Never drive RTL with a trace, patch software, deposit an image,
   force a PC or hardcode a successful response.
3. Implement synthesizable CCU/CA2 and storage behavior as required.
   Preserve synchronous ROS, IBM cycles, byte lanes and stable stalls.
   Check ordered I/O, memory, registers, flags and both socket streams.
   Include public synthetic tests, fast/delayed replay, negative input,
   bounded timeouts, resets and successful reboot. Run isolated live
   only after replay passes and verify consecutive console events.
4. Work autonomously through debugging, regression, routed measurements
   and documentation. Record exact clocks, paths and first divergences.
   Update PLAN.md, docs and this handover and finish with a prompt.

## Copyable prompt

Read NEXT_AGENT.md and preserve the lab. Continue from live IST093I
N16A ACTIVE, offline Read 11 and the modeled scanner outage through
Read 14 and final Attention at 84450. Reproduce the line 23 Set Mode
failure in isolated R5 and explain why E8 survives at 058B5. Compare
line 20 traffic, scanner ownership, L2 service and interval timing.
Keep normal and injected cases separate. Run required regressions
before and after changes, route integrated block RAM ROS once after
RTL changes and update PLAN.md, docs and NEXT_AGENT.md with verified
results, the first remaining divergence and a copyable prompt.
