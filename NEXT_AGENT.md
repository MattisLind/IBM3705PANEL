# IBM 3705 next handoff

## Next task

Trace the NCP dispatch that moves the L4 return of 14920 and lease of
1497C across phase 117 Read setup (command 32, cursor 85214) when the
selection ACK0 delay changes from 180 to 200 ms. Start with the
[buffer trace](docs/verification.md#bsc-report-buffer-trace-2026-12-27)
and the focused logs in `build/bsc-buffer-pool-5tm0bf02`.

1. Follow line 023 completion and the timer service into the L5 path
   around 11EB8–117EA and its L4 calls. Identify the first dispatch
   event that changes the free-pool operation order at both memory
   timings. Use a fresh scratch build for additional observations.
2. Keep the 200 ms replay stopping at Read 85376 before accepting byte
   1628. Record the dispatch event or the first unresolved boundary in
   [verification.md](docs/verification.md).

## Completed buffer trace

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
