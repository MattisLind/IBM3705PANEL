# IBM 3705 next handoff

## Next task

Establish an IBM-specification test for CCU interrupt priority and
resumption. Use the local October 1979 Principles of Operation and
the existing standalone harness in [sim/check.cpp](sim/check.cpp).

1. Audit existing priority, mask, EXIT and storage-stall checks against
   the manual. Record the IBM section or page and the expected sequence.
2. In a fresh scratch build, exercise competing L2 and L3 interval
   requests during a delayed L5 instruction fetch. Check that the bus
   request stays stable until acknowledgement, that the interrupt is
   taken at the documented boundary, and that masking, pending causes
   and EXIT preserve the expected service order and resumed IAR.
   Run the same vector with immediate and delayed memory. Extend the
   standalone harness for any uncovered behavior.
3. Record the result in [verification.md](docs/verification.md). For
   a confirmed mismatch, capture the first divergent cycle before
   changing RTL. Retain the full regression and resource checks below.

Follow with Type 2 CA conformance using the IBM command and status
tables and [sim/ca2.cpp](sim/ca2.cpp). Start with chained and short
transfers, residual counts, and Attention while the host stalls.
Use the terminal and NCP replays as integration regressions.
See the [reordered roadmap](docs/rtl-remediation.md#eight-session-roadmap).

## Completed buffer trace

The [dispatch trace](docs/verification.md#line-023-completion-and-phase-117-dispatch)
shows that line 023 EOT crosses an interval tick at 200 ms. The timer
dispatch moves one tick later and Read setup runs before the L4 return.
Keep the 200 ms regression stopping before byte 1628 at Read 85376.

At both memory timings the 180/200 ms traces first diverge in the
release order at the buffer-header store 0867C and free-count update
086EC. At 180 ms L4 returns 14920 and leases 1497C before L3 handles
Read setup. At 200 ms L3 handles that setup first. NCP later queues
149D8 and 1497C respectively at 074FC. Instruction 07408 writes CW
pointers 49E6 and 498A for Read 85376.

The original Enter path clears and leases a work buffer at L4
08588–08592. With bad BCC, L3 marks receive buffer 141F0 at 0867C
and returns it to the pool at 086EC–086FA. L2 at 024C8 takes 1424C
for the intact retry. The two report CW pointers at Read 84764 are
41FE and 425A. Both timing pairs are recorded in the verification trace.

The latest full suite and lint passed before and after the BSC changes.
The 176 and 180 ms schedules reach IKJ56700A at 85710. The saved
`rtl-utb5zha8` prompt transcript matches `bsc23-ahZCshZ9` byte for byte.
See [the saved guest audit](docs/hercules.md#saved-023-audit-and-offline-peer-limits-2026-12-27).

## Lab safeguards

- Preserve all disks, R5 profiles, sources, KiCad work, captures, builds and
  logs. Use fresh scratch directories. Keep stock R5 LOR behavior at 036AA.
- Keep this investigation offline. For later live work use a fresh isolated
  `INITEST=NO` disk copy with Docker `--network none`. Never run installation
  jobs or supply credentials. Stop at IKJ56700A. Capture unknown CCWs without
  answering and verify new transactions from uninterrupted LOAD at both memory
  timings before answering live.
- Keep CPU comparison bounded by LOAD release, `scanner_run` high in normal
  operation, and peer behavior outside RTL. Preserve connected 84339 separately
  from the outage through 84450.
- Use the [full regression suite](docs/verification.md#full-regression-suite)
  before and after functional changes. Check [resource results](docs/resource-usage.md)
  if touching RTL.

The [eight-session roadmap](docs/rtl-remediation.md#eight-session-roadmap)
and verification status are in the remediation log.
Earlier milestones, lab paths and prompts are in the [handoff archive](docs/handoff-history.md).
