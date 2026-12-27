# IBM 3705 — pre-NCP adapter diagnostics and activation

## BSC follow-up, 2026-12-27

Preserve build/bsc-study-vcQxbplh in full along with all earlier
materials. The saved 023 prompt matched R5 again. No new guest was
started. Keep stock 036AA and stop at IKJ56700A before credentials.
Run the full root command below before and after changes, adding
`replay-bsc-variants` alongside `replay-bsc-tso`. See the
[measured schedules and recovery](docs/verification.md#bsc-response-variants-2026-12-27)
and [IBM monitor rules](docs/type2-bsc.md#modem-and-transparent-traffic-checks-2026-12-27).

Next trace the 92-byte report buffer choices after bad input and
at 200 ms ACK0. Keep the latter as a strict stop at response 1628,
bus 85376. Neither case authorizes live extensions. Use only fresh
network-none INITEST=NO guests if live investigation is needed.
Capture unknown CCWs without answering and prove each new exchange
at both memory timings from uninterrupted LOAD. The existing SDLC
and scanner work below remains open.

## Session 2 handover, 2026-12-27

Start with [the remediation log](docs/rtl-remediation.md), [Type 2
state tables](docs/type2-bsc.md), [regression instructions](docs/verification.md#session-1-scanner-regressions-2026-12-27)
and [ISE results](docs/resource-usage.md). Earlier prompts below are
historical. Preserve all KiCad work, scanner sources, original review,
guests, captures and build/remediate-k2WMBZSh. The base commit alone
lacks all three scanner files. Include untracked RTL, tests and docs
when transferring this working tree.

Session 1 fixed full controller elaboration, first SYN, tagged transmit,
modem and late service behavior. The full root command below remains
the regression set. Start with make check. Use --ibm with check_dual.py
for new poll logs, omit it for historical audits. Both timings passed
connected 84339, 0399A/84748, BSC terminal 84862, BSC prompt 85710
and SDLC prompt 85345. Stop at IKJ56700A before credentials. No live
runs this session. Keep the one-bit RTS turnaround delay and documented
timer phase when comparing timings. No program patches or invented replies.

Next address comprehensive SDLC operation (including tag/flag, stuffing,
abort, continuous D and NRZI), then replace the one occupied slot and
per-word pending bit arbitration with the four IPRs. Preserve first-IN-40
release and L2 snapshot stability. Implement remaining applicable ICW,
47 and scan-limit support before scaling toward four selectable ports.
Use GC30-3004-6 pp.84,90–98 and SY27-0107-6 II B-080, B-310/320 and
III p.113. Test simultaneous pending lines, priority and level preemption
through ports. Keep CCU and CA2 findings separately deferred.

The isolated ISE snapshot controller-real-nf1gqgs4 passed XST and
NGDBUILD. MAP license failure prevents route evidence. Recheck RAM
read-port sharing when adding priority fields. Retain the single-clock
enable model. The six added 023 outputs expose New Sync and clock
selection to future line hardware. No board assignment was made.

## Historical starting point, 2026-12-25

**BSC TSO userid prompt reached on T16A23A1. Stop before credentials.**
The R5 guest build/bsc23-ahZCshZ9 and live Verilator guest
build/host/rtl-utb5zha8 produced identical 213-byte TN3270 transcripts.
LOGON, PA1, LOGON reached IKJ56700A ENTER USERID -. The 3274 stayed
active. See [live evidence](docs/hercules.md#live-023-userid-prompt),
[replay](docs/verification.md#023-terminal-2026-12-25) and the
[continuation prompt](#copyable-prompt). Preserve build/bsc23-*,
rtl-3t7jcnav, rtl-utb5zha8, rtl-34kudq29, build/tso20-*, both new
ISE directories and all earlier experiments and evidence.

Preserve the entire lab, especially build/act02, rtl-ys8jepcc,
build/pu20 (including its private R5 captures and scratch sources),
build/controller-real-wx7wszx6 and every disposable guest.
The earlier sections below are historical. See the current
[continuation prompt](#copyable-prompt), [live evidence](docs/hercules.md#live-station-branches-2026-12-25)
and [two-line reproduction](docs/verification.md#two-line-prototype-outside-the-fpga-source-set).

The integrated RTL and original NCP reached IST093I for P16A20A,
T16A20A1 and T16A20A2 in rtl-c3cm_zjp. In rtl-blv7hnml an actual
TN3270 Enter produced the MVS UNSUPPORTED FUNCTION screen through
the simulated 3274. In rtl-p5aq3z1e P16A23A and T16A23A1 also
reached IST093I. The historical replay-bsc23 stops at the 023 transmit request,
0399A, offset 84748. Keep this boundary separate from the experimental
second serializer and receiver in build/pu20/both. Preserve its live
guest rtl-ieldeq1a. Both 3271 polls received EOT with 108 SDLC RR
exchanges between polls. Only the first EOT was shifted into RTL.
Run `python3 -B scripts/host/check_dual.py build/host/rtl-ieldeq1a`
and `python3 -B scripts/host/check_dual.py build/pu20/both/test`.

The BSC pre and final suites and lint passed in build/bsc23-AxblDHBS/pre
and build/bsc23-AxblDHBS/integrated.log. Repeat before and after changes from the root
using the following command and save new logs separately.

```sh
make check replay-smoke replay-ncp host-ncp-check replay-break replay-write replay-write2 replay-write3 replay-load replay-diagnostic replay-initest-next check-validity check-ca2 check-adapters check-initest-handoff check-initest-slice check-initest-plan replay-activate replay-peer replay-line23 replay-connected replay-select23 replay-write23 replay-noop23 replay-select52 replay-read02 replay-act31 replay-act09 replay-act03 replay-act32 replay-act02 replay-idle20 replay-enter replay-bsc-tso replay-tso20 && verilator --lint-only --top-module ipl rtl/*.v
```

Use ISE_NETWORK_NONE=1 make resources once after RTL changes.
The final snapshot controller-real-6_gnu2uw matched all staged inputs.
XST estimated 4453 LUTs, 1269 registers and one block RAM.
MAP failed license host ID validation. No timing claims are available.
Everything below except the final prompt is historical.

## Prior boundary, 2026-12-24

**L16A23 reactivated with simulated leads.** Preserve build/act02
and rtl-ys8jepcc. See [live events](docs/hercules.md#l16a23-reactivated-2026-12-24)
and [offline checks](docs/verification.md#l16a23-act-read-from-load-2026-12-24).
The ACT Read released with 44 bytes, 0D and control 2000.
A second IST093I L16A23 ACTIVE followed. No further host input
arrived in 15 seconds. Offset 84455 is the capture end.
Both full suites and lint passed in build/act02/pre and post.
Post includes replay-act02. No RTL change or new route.

### Previous ACT 32 boundary

**ACT 32 released with 0C, ACT Read unanswered.** Preserve
build/act32 and rtl-29zu8n57. See [live events](docs/hercules.md#l16a23-act-32-2026-12-24)
and [offline checks](docs/verification.md#l16a23-act-32-from-load-2026-12-24).
Only one IST093I for L16A23. Full suites and lint passed in
build/act32/pre and post. Post adds replay-act32. No RTL change
or route. The next header is from the new live guest only.

### Previous ACT 03 boundary

**ACT 03 and Attention released, 32 unanswered.** Preserve
build/act03 and rtl-grssypdw. See [live events](docs/hercules.md#l16a23-act-03-and-attention-2026-12-24)
and [offline checks](docs/verification.md#l16a23-act-03-from-load-2026-12-24).
The first remaining command is 32 count 0001 at 84439. There is
only one IST093I for L16A23. Both full suites and lint passed in
build/act03/pre and post. Post adds replay-act03. No RTL change
or route.

### Previous ACT Write boundary

**ACT 09 released, 03 unanswered.** Preserve build/act09 and
rtl-as8o0t6w. See [live Write](docs/hercules.md#l16a23-act-write-2026-12-24)
and [replay](docs/verification.md#l16a23-act-write-from-load-2026-12-24).
The first remaining command is 03 count 0001 at 84431. No second
IST093I for L16A23. Both suites and lint passed in build/act09/pre
and post. Post adds replay-act09. No RTL change or route.

### Previous ACT selection boundary

**ACT accepted, 31 released, 09 unanswered.** Preserve build/react23,
rtl-9pl99qj7 and rtl-pc0j1p7q. See [live events](docs/hercules.md#l16a23-act-after-ist105i-2026-12-24)
and [offline checks](docs/verification.md#l16a23-act-selection-from-load-2026-12-24).
Both suites and lint passed in build/react23/pre and post. Post
adds replay-act31. No RTL change or route. The next write has only
an isolated offline probe. See the prompt below.

### Previous Read boundary

**IST105I L16A23 NODE NOW INACTIVE** followed the live Read release.
Preserve build/inact02 and rtl-9zys6fvx with all earlier evidence.
See [offline Read](docs/verification.md#l16a23-inact-read-from-load-2026-12-24)
and [live result](docs/hercules.md#l16a23-inactive-2026-12-24).
make live-read02 stops at 84397. No pending header was captured.
Both suites and lint passed in build/inact02/pre and post. Post adds
replay-read02. The strengthened IST105I check passed on the saved
guest and rejected four altered copies. No RTL change or route.

### Previous 52 boundary

Preserve build/inact52 and rtl-o2fm0ro1 along with all earlier evidence.
See [offline 52](docs/verification.md#l16a23-inact-52-from-load-2026-12-24)
and [live 52](docs/hercules.md#l16a23-inact-52-2026-12-24).
make live-select52 stops after 52 release. The first unanswered
header is 02 at 84389. Full suites and lint passed in build/inact52/pre
and post, adding replay-select52 in post. No RTL change or route.

### Previous Attention boundary

Preserve build/inact03 and rtl-1i8eej8c along with all earlier evidence.
See [offline 03](docs/verification.md#l16a23-inact-03-from-load-2026-12-24)
and [live Attention](docs/hercules.md#l16a23-inact-03-and-attention-2026-12-24).
make live-noop23 stops after Attention release. The first unanswered
header is 52 at 84381. Include replay-select23, replay-write23 and
replay-noop23 in both suites going forward. Full suites and lint
passed in build/inact03/pre and post, adding replay-noop23 in post. No RTL changes or route.

### Previous write boundary

Preserve build/inact09 and rtl-0kscvo75 as well as all earlier evidence.
[Offline write checks](docs/verification.md#l16a23-inact-write-from-load-2026-12-24)
and [live outcome](docs/hercules.md#l16a23-inact-write-2026-12-24)
passed through 09 release. Add make replay-select23 and replay-write23
to both suites. Full checks and lint passed in build/inact09/pre and
post, with the new target in post. No RTL change or route.
make live-write23 leaves 03 at 84373 unanswered.

### Previous selection boundary

Preserve build/inact51 and rtl-fn33dzhe. See [offline checks](docs/verification.md#inact-selection-from-load-2026-12-24)
and [live outcome](docs/hercules.md#l16a23-inactivation-selection-2026-12-24).
Add make replay-select23 to the full before/after suite. Both suites
and lint passed in build/inact51/pre and post (new target in post).
No RTL changes or route. make live-select23 stops after 51 release.
The first unserved input is 09 at 84347. See the prompt below.

### Previous connected boundary

**N16A, L16A20 and L16A23 ACTIVE on live RTL with simulated leads.**
Preserve build/live12, rtl-q8_7m4v6 and rtl-d7uky1_l. Read the
[live evidence](docs/hercules.md#live-connected-retries-2026-12-24)
and [checks](docs/verification.md#connected-live-checks-2026-12-24).
make live-connected stops after Read 12, 44 bytes and 0D. No host
input arrived for 15 seconds. Separately make live-inactivate23
requested VARY INACT after both links activated. The first header
at 84339 is 51 count 0001, recorded only. No release yet. Full
regressions and lint passed in build/live12/pre and post2. No RTL
change or route. Older boundaries below are historical.

Preserve build/read12, build/setmode, build/line23, build/peer11, build/read6,
all build/x403 evidence, build/service, build/wrap26, build/diagnostics,
every rtl-* guest and every routed build. Read Preserve the lab below.
Work in a fresh ignored directory. Skip diagnostic media searches.
Steps 1–6 passed for installed YES. Step 7 reached IST093I from
uninterrupted NO LOAD. Earlier boundaries below are historical.

### Earlier evidence

The disconnected live run ends at Read 10, N16A ACTIVE with both links down.
Preserve rtl-dx92cqu8 and rtl-otl72qwb. See [live evidence](docs/hercules.md#live-n16a-activation-with-idle-lines-2026-12-24).
Run make replay-activate, replay-peer, replay-line23 and replay-connected. The first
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

### Isolated R5 result and next investigation

Read the [R5 reproduction](docs/hercules.md#isolated-r5-line-23-reproduction)
and [status path](docs/verification.md#line-23-pending-status-in-stock-r5).
Stock R5 matched Read 12. It never issues retry Set Mode on 23.
At first Disable, 036AA leaves C set because of stale Rfld=0.
036AC branches to DTRCKMD. Timer 097FA generates E8 at 058B7,
035EE restores it as pending status and retry 03684 forces Disable.
058AE stays F4 at the 06E8 report. Only the injected RTL case
retains E8 at 058B5 through enable timeout.

Preserve build/setmode including bothLOR, bothCorrected, pre and
final. Full regressions and lint passed with new public and replay
checks. No RTL change or route. Discard bothFix as evidence due to
a bind collision. Use separate network-none containers for each run.
The corrected selector and RTL take 036AE and store 9C. Connected
retry differs from stock at Read 12 payload index 23, suffix 635.
No-carrier RTL differs at 671. The earlier driver stopped on the first receive.

### Healthy Read 12 and next boundary

Preserve build/read12 including both12, run, play.py, pre, post,
route and audit. See [R5 framing and ownership](docs/hercules.md#corrected-r5-terminal-read-12-2026-12-24)
and [connected replay](docs/verification.md#healthy-connected-read-12-2026-12-24).
Fresh FIX=1 and healthy RTL agree through all 44 bytes and terminal
0D at suffix 656. No further command was issued. Bus offset 84339
is the end of the Read header. Do not send the stock chained Read.
Immediate DSR releases at 1337856/3763713. With DSR after five
IN 44 reads per line the clocks are 1338198/3764497. RTL now
services low DSR at PCF 4/5 and returns to 2. R5 sampled high DSR
on 20 and repeated PCF 5 with low DSR on 23. The simulated delays
are controlled tests. All 70 R5 issues paired with the right owner.

The full before/after suite and lint passed (build/read12/pre and
post). The single integrated block RAM ROS route controller-real-0sb28y35
used 1273 slices, 3885 LUTs, 1127 registers and two RAMB8BWERs.
Minimum period was 16.092 ns with zero timing errors. Staged sources
and effective ROS matched (build/read12/audit).

Keep scanner_run high, CPU comparison through load release only
and traces out of RTL. No host command follows 84450 in the old
capture. Defer X602/X627.

### Completion checks

Run the [full regression list](#regression-and-measurement-requirements-for-all-seven-steps)
before and after changes, plus

    make check-ca2 check-adapters check-initest-handoff check-initest-slice check-initest-plan replay-activate replay-peer replay-line23 replay-connected replay-select23 replay-write23 replay-noop23 replay-select52 replay-read02 replay-act31 replay-act09 replay-act03 replay-act32 replay-act02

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
      verilator --lint-only --top-module ipl rtl/*.v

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

## Historical activation prompt

Read NEXT_AGENT.md and preserve the lab, build/setmode, build/read12,
build/live12, build/inact51, build/inact09, build/inact03, build/inact52,
build/inact02, build/react23 and all guests including rtl-fn33dzhe,
rtl-0kscvo75, rtl-1i8eej8c, rtl-o2fm0ro1, rtl-9zys6fvx, rtl-9pl99qj7
and rtl-pc0j1p7q. Continue from IST093I for N16A and both links,
INACT L16A23 through IST105I, then ACT L16A23 accepted with IST097I.
Preserve build/act09, rtl-as8o0t6w, build/act03 and rtl-grssypdw.
Preserve build/act32 and rtl-29zu8n57. Preserve build/act02 and
rtl-ys8jepcc. The ACT Read at [84447,84455) released with 44
bytes, 0D and control 2000. A second IST093I L16A23 ACTIVE
confirmed reactivation with simulated leads. No further input
arrived in 15 seconds. For a follow-up, first run replay-act02,
then use a fresh isolated NO guest to capture the next requested
operator action after the second IST093I. Stop before replying to
any new command and verify it offline from uninterrupted LOAD.
Never replay the stock chained Read. Keep stock R5 036AA and outage
through 84450 separate. Keep scanner_run high and end CPU comparison
at load release. Run required regressions including replay-select23,
replay-write23, replay-noop23, replay-select52, replay-read02,
replay-act31, replay-act09, replay-act03, replay-act32 and replay-act02
before and after changes. Route integrated block RAM ROS once
after RTL changes. Update PLAN.md,
docs and NEXT_AGENT.md with verified results and a copyable prompt.

## Deferred two-line and BSC work

Read NEXT_AGENT.md, PLAN.md, docs/architecture.md, docs/verification.md,
docs/hercules.md and docs/resource-usage.md first. Preserve the entire
existing lab, dirty work, captures, guests, routes, build/act02,
rtl-ys8jepcc, build/pu20 and its experimental two-line sources.
Never run installation jobs or edit original disks or reference profiles.
Use fresh directories, network-none Docker and disposable INITEST=NO
copies. Run the full suite at the top of NEXT_AGENT.md before and after.
Keep scanner_run high, CPU comparison through LOAD release only,
synchronous ROS, cycle timing, stable stalls, byte lanes, reset and
reboot. Keep stock 036AA, the outage through 84450 and historical
chained Read separate from connected offset 84339.

Continue from the live 3274 Enter exchange and the separate BSC scanner
prototype documented in docs/verification.md. Reproduce both timings
and check the exact R5 and IBM responsibilities for synchronization,
turnaround and final mark bits. Integrate line 023 with independent
clock enables, CTS and error handling. Retain the old 0399A boundary.
Use a powered 3277 on i3271 to study station polls, transparent mode,
block checks, retries and contention with 020. Confirm NCP makes the
decisions. Use independent serial tests, negative inputs and recovery.
Investigate the 9600 bit/s ACTPU dependency. Continue autonomous CPU,
timer and scanner execution across host waits with bounded pacing.
Work toward a positive application session. Capture new commands
without answering, verify uninterrupted replay before extending live,
and preserve all guest evidence. Run ISE_NETWORK_NONE=1 make resources
once after integration, verify staged inputs and report any license
blocker. Update the plan, evidence, limitations and continuation prompt.

## TSO handover

Full historical pre/post suite, lint and dual-line checks passed.
Keep build/tso20-8Vp6xj6x/{pre,post,verified3,target}. No integrated RTL
changes or resource rerun. Include replay-tso20 in future suites.

**R5 and live RTL reached IKJ56700A ENTER USERID - on T16A20A1.**
The 136 pre-authentication terminal bytes match. No authorised account
source was available. No login, READY, command or LOGOFF was attempted.
Preserve the two R5 references build/tso20-8Vp6xj6x and
build/tso20-IUaoBmdC, the wrapper check build/tso20-PF1djihT,
every rtl-* guest including rtl-34kudq29
(success) and rtl-dw69rgw8 (zero-delay ordering), and all earlier
materials listed at the top. Do not boot those directories.

Use [reference reproduction](docs/hercules.md#sdlc-tso-reference-2026-12-25),
[live checks](docs/hercules.md#live-rtl-userid-prompt) and
[transaction table](docs/verification.md#tso-prompt-replay-2026-12-25).
Run `make replay-tso20` and `make live-tso20`. The latter creates a
fresh isolated guest. Last verified offset 85345, 1756 assignment
response bytes and 24 tags, INCWAR 5860, control 2000, no residual.
The terminal is at address 80, unprotected field starting after 25.
UNSUPPORTED FUNCTION is an intermediate SSCP screen even on the way
to the prompt. The undoubled FF in the 3274 Query needs the measured
s3270 compatibility handling. Retain the 336-bit test turnaround for
NOTIFY. With zero delay VTAM sent an SSCP Write before BIND and the
live verifier correctly stopped at the unexpected header.

Existing capture modes are unsafe for credentials. Do not feed real
credentials to these targets. Obtain an authorized lab account via a
private source and design a separate no-record path before typing.
The current controller and bridge are bounded. They stop after the
prompt acknowledgement. Eliminate blocking host waits for interactive
operation without relaxing verification of the deterministic mode.

## Previous TSO investigation instructions (historical)

### What is proven

The pinned R5 experiment in `build/pu20/enter` and the live RTL guest
`build/host/rtl-blv7hnml` returned identical 39-byte connection and
32-byte UNSUPPORTED FUNCTION records. The test sent an empty Enter
(`7D4040 FFEF`). It never attempted the documented TSO procedure.
The cause of that screen and the readiness of TSO for this LU remain
unproven. Establish the R5 result before considering MVS changes.

Use `make replay-display replay-enter` and compare the two terminal.bin
files with `cmp`. The branch point for new keyboard input is the powered
ACTLU Read release at **84531** after uninterrupted LOAD via 84339.
Wait for IST093I T16A20A1 ACTIVE before typing. Offset 84671 is the end
of the existing empty-Enter regression. A Clear action may already
diverge from that experiment. Preserve both tests independently.

### First experiment

Read `build/pu20/detail/src/README.md` lines 354–358. Use the first
LU on 127.0.0.1 port 32741 inside the isolated guest. The 3274 line
socket is 37520. Keep the existing preconnected 3274 startup order.
The 3271 NETSOL procedure belongs to a different line.

Stage a fresh reference from the project root in Bash. Only copy
known inputs. Never boot a preserved guest directory.

```bash
set -eu
running=$(docker ps --format '{{.Image}}')
if echo "$running" | grep -q ibm3705-host; then exit 1; fi
d=$(mktemp -d "$PWD/build/tso20-XXXXXXXX")
echo "$d"
cp -R build/host/ncp/{mvs.cnf,dasd} "$d/"
cp build/pu20/enter/{i3705,i3274,i3271,r5.cnf,start.rc,terminal20.py,run} "$d/"
mkdir "$d"/{jcl,prt,log,pch}
touch "$d/jcl/dummy"
```

Before launching, adapt the copied terminal client or use an available
scriptable TN3270 emulator in the isolated lab. The copied client still
sends empty Enter. Check the 120-second run window and 64 MB file limit.
Keep timeouts bounded. Execute in the same shell after making the changes.

```bash
docker run --rm --network none -v "$d:/lab" -v "$PWD/build/host/install:/work/install:ro" -w /lab ibm3705-host:24.04 timeout 170 bash run
```

Use RESET, CLEAR, RESET, type `LOGON APPLID(TSO) LOGMODE(MHP3278E)`,
then press **SYSREQ**. Determine which actions are local and capture
the actual TN3270 records, including IAC escaping and EOR. Verify the
emulator's SYSREQ encoding against the pinned controller. A Telnet
interrupt handler alone does not establish SYSREQ semantics. Decode
the 3270 presentation space and fields before sending further input.
Keep captures private and exclude secrets from logs, fixtures and docs.
The copied run records all TCP traffic. Stop that capture before any
credential entry and check other traces for sensitive data too.

### Moving the reference to RTL

- Correlate terminal records, 3274 line frames, scanner requests, timer
  activity, channel bytes, CCWs, Attention, releases and VTAM messages.
  If stock R5 fails, first check the key sequence, LU, TSO availability,
  VTAM application and logmode definitions. Record the first divergence.
- Inspect `scripts/host/{terminal20,serial20,live,stations}.py` and
  `sim/{replay.cpp,assignment.h,sdlc.h}`. The live bridge calls
  `Peer.enter()`. Its record lengths, response checks and the C++
  peer are specific to the old exchange. Changing the keyboard bytes
  alone is insufficient. Preserve the existing R5 marker conversion
  and independent serial FCS checks. Start with the verified 4800 bit/s
  simulation timing. Keep actual peer responses external to RTL.
- Add separate bounded replay and live targets, suggested names
  `replay-tso20` and `live-tso20`. Both targets now exist.
  Run both memory timings through every new boundary before answering
  it live. Compare decoded screens with R5 and explain variable fields.
- Distinguish application selection, a TSO sign-on prompt, authentication
  and an operational session. With authorized lab credentials demonstrate
  READY or the configured initial application, a harmless command such
  as TIME where supported, its response and clean logoff. If blocked,
  preserve the last verified boundary and state exactly what is missing.

## Copyable prompt

Read NEXT_AGENT.md, PLAN.md, docs/architecture.md, docs/verification.md,
docs/hercules.md and docs/resource-usage.md. Preserve the entire lab,
all disks, R5 profiles, sources, captures, builds and test logs. Recheck
build/host/rtl-utb5zha8 with scripts/host/check_bsc23.py and compare
build/bsc23-ahZCshZ9. Keep the 85710 prompt boundary. Never supply
credentials. Use fresh network-none INITEST=NO guests only and never
run installation jobs. Keep LOAD-only CPU comparison, scanner_run high,
84339 connected activation and separate outage, 84748, ENTER and SDLC
TSO tests. Run the full suite above before and after changes. Investigate
alternate BSC response timing, error recovery, transparent mode and
modem behavior against IBM documentation. Preserve stock R5 LOR behavior.
Verify every new transaction offline from uninterrupted LOAD at both
memory timings before live use. Capture unknown CCWs without answering.
Keep peer emulation outside RTL. Report limitations and update all docs.
