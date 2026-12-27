# Hercules host reference (PLAN step 4)

## Running the lab

Use Docker on arm64, Git, Python 3, Make and a native C compiler for the existing reference target. Set TK4 to a local TK4− Update 08 distribution directory (default ../Downloads/tk4-_v1.00_current). scripts/host/tk4.sha256 pins the local installation, including its previously used disk images. Other copies of TK4− may have different hashes. Review differences before changing the manifest.

    make host-build
    make host-check
    make host-mvs

The build uses Ubuntu 24.04 arm64 pinned by digest in scripts/host/Dockerfile. Package updates are taken from the Ubuntu repositories at build time. The source archive is Hercules_for_TK4-_Update_08.tgz (Hercules reports 4.00). The build uses its ARM and 64-bit source variants. The R5 reference revision is 73994e8d6b1dd3b20903a7cb4da9fbeb70b84ea4. R5 provides both the replacement comm3705.c and ncpssp.3350. Their SHA-256 values are respectively:

    f3a24cb57869a699da433a83465de73f3017e4bf1b90b3ad2399038c899e0b17
    b568d6f22beb1c9eeec81bbef6eceae79c3e93bc529d335215888724d29947fe

TK4− uses a Hyperion-style device table with a 16-bit CCW count. finish.sh selects those fields, removes the older halt_device assignment and explicitly links the utility, DASD and tape libraries. r5.sh builds i3705, i3274 and i3271 with loopback selected in the network interface search. instrument.py enables adapter logging, snapshots RAM during Write IPL and records up to 128 post-poll instructions. It suppresses repeated polling at 0194–019E when the interrupt bit is clear. No CPU instruction or channel completion is supplied by the instrumentation.

Only the build uses external networking. At runtime both processes share loopback in a network-isolated container. The original TK4− directory is never mounted into Docker. All generated files are local to build/host. The MVS target replaces its working DASD copies on every invocation. Treat them as disposable. Hercules quits after collecting evidence, without an orderly guest shutdown. Several input CCKD volumes showed header/free-space inconsistencies. Hercules checked and rebuilt free space on the copies. All captures and disk images stay out of version control.

## Synthetic channel program

scripts/host/smoke.rc deposits a short S/370 program at 0100. SIO addresses 0660, then LPSW enters disabled wait. The CAW at 0048 selects a single Write IPL CCW at 0200 sourcing 14 bytes from 0300. The host and the threaded R5 CPU run independently. R5 boots maxiROS with 256 KiB. No MVS or NCP is used in this test.

| Observation | Result |
|---|---|
| TCP on port 37051 | Bus connected first, tag second. Device identification 06 60 on bus. |
| Bus header | 05 xx xx xx 00 00 00 0E. Address bytes vary because R5 comm3705.c leaves them unset. |
| Payload | A803 000E 11C8 800C 5144 5774 A803 |
| ROS OUT 50 at 0188 | INCWAR 01FA selects 8FF8 0400. Maximum count 03FE. |
| Transfer | 0400–040D changed to the payload, next address 040E, remainder 03F0 |
| ROS LH at 01EE | R0 loaded from 01FE, level 1 enters the module at 0404 |
| Module | Clears R1, sets 0C00, writes status via OUT 54, acknowledges via OUT 57 using ROS R7=0018 and loops at 040C |
| Completion | Bus status 0C (channel end and device end). Tag connection established, no attention required. |

The halfword at 0402 is the transfer length. A first experiment using an end address instead returned status 01. The positive regression checks the actual payload, RAM, entry, loop and returned status. The wire checker reassembles each direction by TCP sequence number. R5 itself still relies on individual recv calls in places. Fragmentation and reconnect tests remain open.

Look under build/host/smoke for channel.pcap, console.log, r5.log, trace_A.log, trace.log and after-05.bin. Use `python3 scripts/host/packets.py build/host/smoke/channel.pcap` for raw TCP payloads. Captures contain uninitialized CCW bytes and should remain local. This historical smoke capture is used by `make replay-smoke`.

## MVS and VTAM

The MVS run starts from the local TK4− configuration and DASD manifest, retains the 3215-C operator console and adds NCPSSP at 0244 and the R5 adapter at 0660. It omits HTTP, guest-issued host commands, optional includes and other emulated 3705s. It uses the installation's normal automated NET startup. The existing automation also tries other network definitions whose devices are absent. The timed replies in mvs.rc were tested on this machine. Inspect build/host/mvs/console.log and log/hardcopy.log if a different machine boots more slowly.

The system IPLs from 0148. MVS reports 660 as an online 3705 and 244 as an online 3350 with VOLSER NCPSSP. VTAM reports IST020I. The stock loader reports IFL003I and IST270I for N07, but a capture showed CCWs 03, 03 and 31, with no 05. N07 subsequently failed with IST606I. Treat this as a negative control for the TK4− simulated loader. It does not show a real NCP load.

The NCPSSP volume contains the libraries named in R5's README. inspect.sh extracts the sample list, NCPGEN JCL, N16A source and LNKLST00 for local review. N16A specifies CU 660, Type 2, 128 KiB, SDLC 020 (P16A20A, T16A20A1 and T16A20A2), BSC 023 (P16A23A and T16A23A1). Before live NCP testing, use the matching 128 KiB reference or generate a validated 256 KiB variant. The standalone bootstrap test uses 256 KiB. N16A uses the 128 KiB configuration.

## Stock TK4− stage 1 control

scripts/host/stage1.jcl feeds the supplied SYS1.NCPSAMP(N16A) directly to CWAX00 in SYS1.SSPLIB. The shipped job contains SCRATCH statements and expects updates to system datasets. The local test instead allocates temporary object and punch datasets on the NCPSSP copy. A previous attempt to write SYS1.NCPSTG1 was denied by RAKF (S913). The pre-existing SYS1.NCPSTG1 deck named N17B. Neither that deck nor a loader console message establishes that N16A was built.

The new job produced RC 0000 for CWAX00 and RC 0000 for IEBGENER. The checker extracts the 1,063-line generated listing, S1 through S17 and NAME N16A(R), into build/host/mvs/n16a-stage1.listing. Its source is JES2 printer output in prt/prt00e.txt. This control stops before assembly and link.

## Installation guide cross-check

The [R1 installation procedure](https://github.com/snhstq/IBM3705_R1/blob/main/EMU3705_Install_procedure.pdf) (v2.2, December 2021, pp. 1–5) makes two independent changes. It replaces the Hercules device source and replaces the simulated MVS loader. It recommends Hercules 3.13 and warns against the bundled 2012 TK4− build. This lab uses that source with the R5 device and ABI adjustments described above. The synthetic 05 confirms that path works for this command. It does not certify general compatibility.

Read-only dasdcat extraction from the working disks yielded these different IFLOADRN member streams.

| Library | Volume | Bytes | SHA-256 |
|---|---|---:|---|
| SYS1.LINKLIB | MVSRES | 962 | ba869fccbefddc426e2a69aad85a2564d852f763dc57184dc0b57788a34da5cc |
| SYS1.SSPLIB | NCPSSP | 13360 | 07c1a2fec7d7853506eba4dcf816cf71ba5d72491013b4cbc0c94bca47aae9be |

R1 copies the SSP member over the LINKLIB member. The [pinned R5 instructions](https://github.com/snhstq/IBM3705_R5/blob/73994e8d6b1dd3b20903a7cb4da9fbeb70b84ea4/README.md#catalog-datasets) instead catalog the SSP libraries, add SYS1.SSPLIB to the active LNKLSTxx and NCPSSP to VATLSTxx, remove the shadowing LINKLIB member and re-IPL. On the stock disks LNKLST00 lacks SYS1.SSPLIB and VATLST00 lacks NCPSSP. Verify the active suffixes before making changes. R5 N16A uses VTAMLIB, so the R1 NCPLOAD-specific APF and NET changes do not apply to this generation. Keep the existing negative control intact and use a separate disposable profile for the real loader.

## Real SSP loader on isolated NCP disks

The separate `build/host/ncp` profile uses 128 KiB R5 and a fresh copy of the TK4− disks. On this run eight N16ALNK steps returned 0000 and nine returned 0004. The link editor reported IEW0461 unresolved references during intermediate linking. The offline VTAMLIB directory contained N16A after shutdown.

Run `make host-ncp-check` against the completed run. The checker verifies the SSP member digest, LINKLIB inventory, configuration, job results, socket capture, RAM dump, instruction trace and VTAM messages. The captured sequence began with 03 03 04 03 04 05. The 05 transferred 264 bytes beginning 01 00 01 08 BA 00 04 12 into 0400–0507 and returned 0C. Execution went from 01EE through 0404 to 0412. VTAM reported IST270I, IST093I N16A ACTIVE and zero errors on 660. The original run's capture, trace and logs are also under `evidence/`. The Verilator implementation still stops at the channel poll.

Both lines initially failed without peers. After attaching i3274 on line 20 and i3271 on line 23, VTAM activated L16A20. L16A23 received IST612I despite the BSC socket connection. Terminal sessions remain unverified.

### Reproduce on fresh disks

Keep the entire lab private. Job cards contain credentials and logs can contain guest data. Supply TK4_USER and TK4_PASSWORD through the local environment for an authorized lab account. Restrict access to the build directory. Use the host build above first.

1. Run `python3 scripts/host/prepare.py ncp` once. It refuses to overwrite an existing profile. Run `make host-ncp-start` in a dedicated terminal. It inventories the stopped disks, starts capture and IPLs 148. In another terminal monitor `build/host/ncp/console.log` and `prt/prt00e.txt` under the same directory. Wait for JES2 and VTAM startup to finish.
2. Run `python3 scripts/host/loader.py catalog`. Confirm CAT3705 RC 0000 and LISTCAT for all seven libraries. Check IEASYS00 for LNK=00 and VAL=00.
3. Run `python3 scripts/host/loader.py config`. Verify CFG3705 RC 0000 for all four steps. This adds SYS1.SSPLIB and NCPSSP, limits ATCCON01 to local startup nodes and copies N16A into VTAMLST.
4. Run `python3 scripts/host/loader.py remove` only on this copy. Verify IDC0549I for IFLOADRN and RM3705 RC 0000. Shut down as described below. Move commands, console.log, prt/prt00e.txt, log/hardcopy.log, capture and traces into a setup archive, retaining the directories. Redact passwords from the submitted JCL. Run `make host-ncp-start` again. Check LINKLIB.members for absence of IFLOADRN and confirm IST020I.
5. Run `python3 scripts/host/loader.py generate` and wait for both N16AGEN steps and the complete printed deck.
6. Run `python3 scripts/host/loader.py assemble`. It validates the 17-step listing and changes the VTAMLIB output disposition to SHR. Check N16ALNK through S17 for codes 0000 or 0004.
7. Append `/v net,act,id=N16A` as a line to `build/host/ncp/commands`. Wait for IST093I, then append `/d net,id=N16A`. Allow time for link retries. Shut down, redact the remaining job cards, and run `make host-ncp-check`.

For shutdown append each command on its own line to commands. Start with `/f bsppilot,shutnow`. Monitor the console for HASP099. On this run NET remained after HALT QUICK and required `/z net,cancel`, which ended NET with S0A9. After HASP099 issue `/$pjes2` if needed. Wait for HASP085, issue `/z eod`, wait for IEE334I, then issue `/quiesce`. After disabled wait 000A0000 00000CCC send `stopall`, `sysclear` and `quit`. Complete shutdown before the lab's 40-minute timeout.

## Current RTL load verification

The installed profile is a preserved reference. The installation instructions
above document its creation. For ongoing work, check `docker ps` with the
reference guest stopped and use `make live-load` on a fresh isolated copy.
See [full N16A verification](verification.md#full-n16a-load) for prerequisites,
logs and boundaries. Hercules reported IST270I and sent 31 after the RTL
returned 8C. The RTL runs stop before 31 acceptance. Only the software R5
reference demonstrates IST093I.
Run `make live-diagnostic` to require both deterministic outcomes first.
The disposable run build/host/rtl-pm9ssyzy/console.log shows IST270I
and CCW 31 count 0001. The consecutive event checker verified all 326
releases. build/startdiag/live records the same CXFPRIOR clocks as
fast replay. The sample disables INITEST. See [the distinct CSB1
check](verification.md#n16a-startup-validation) for the pass criterion.

In the preserved reference, streams_for reconstructs 84,450 bus and
1,113 reply bytes. The 31 header at decimal 83766 precedes 09 count
0016 at 83774. trace_A.log shows CARNSTAT 8C then the 31 register
snapshot. These are software observations beyond the RTL stop.


## INITEST=YES experiment

All paths in this section are relative to build/initest. These are
private, stopped disposable copies. Preserve them and the original NO
profile. The experiment used 128 KiB R5, the existing capture instrumentation
and isolated Hercules on loopback with networking disabled.

* ncp/prt/prt00e.txt records a one-operand edit in VTAMLST(N16A),
  CWAX00 and CARDS RC 0. The extracted 40,608-character stage 2 deck
  matched the NO deck exactly. S1–S17 completed with RC 0 or 4.
  The first activation reached IST093I but IST197I had read the old
  VTAMOBJ. Its first 327 headers (excluding variable addresses) and
  payloads matched the NO profile through 31.
* On the disposable guest only, IEHPROGM renamed the cached member
  SYS1.VTAMOBJ(N16A) to N16ANO. In the next copy, yes/members and
  yes/source.txt verify the old object was set aside and YES was in
  the source. Activation issued IEC130I and IST272A. CANCEL gave
  IST070I. Reply U would bypass the test. The NET procedure lacked
  the DD. The N16DD job added the following line in SYS1.PROCLIB(NET)
  on this copy before shutdown.

      //INITEST  DD  DSN=SYS1.SSPLIB,DISP=SHR

* test/net.txt verifies the DD. The new activation reused the newly
  built YES object. SYS1.SSPLIB has IFL3705A, B, D and E. See IBM
  [SC30-3348-0, loading under MVS](https://vtda.org/docs/computing/IBM/Mainframe/SysSoft/DataComm/SC30-3348-0_NCP-SSPGenerationLoadingGuide_May86.pdf#page=121).
  The initial test is a separate program loaded before NCP.
  test/console.log shows 05 count 0300 instead of 0108 and a retry.
  test/channel.pcap contains two identical 768-byte payloads. The
  first status was 0D, followed by Sense 00 and status 0C. The second
  IPL was sent but never completed. Limit reads of test/r5.log to
  the first 4096 bytes because SIMH repeated prompts after stopping.
  Use a blocking stdin for future runs.

The [revised RTL replay](verification.md#initest-comparison) returns
0C on the first IPL. The remaining capture belongs to the R5 error
path. Two new runs establish the normal-status path below.

### YES continuation after 0C

The stopped build/initest/yes disks include the completed N16DD job.
Each invocation of `make live-initest` or `make live-initest-next`
uses scripts/host/live.py to check Docker, copy these disks and the
configuration into a fresh build/host/rtl-* directory, and activate
N16A with t+0660 enabled. The separate initest_live.py bridge accepts
bus then tag on isolated loopback. The wire log records monotonic ns,
direction relative to the bridge and hex bytes. No tag bytes were sent
or received. Sense data and status are separated by 100 ms. Capture
ends 12 seconds after the last RTL response with a 64 KiB traffic limit.
Keep both directories private, including wire and console.log.

* rtl-jsi7du7k stopped responding after the first IPL. HHC01312I
  reports 0C00 residual 0000 for 05. Its flags 60 chain to a NOP
  03 count 0001, flags 20. The wire chain byte is 40.
* rtl-q460j4iv also completed that NOP. The device released both
  commands. HHC01316I shows the guest CSW 0C00 count 0000 at CCW
  address FF4260. The next channel program sent 01 count 0200 with
  all 512 bytes. No reply was sent for 01. This establishes channel
  completion through 03, without identifying the guest issuing routine.
  See [replay](verification.md#yes-continuation).

### What the repeat IPL establishes

The console records two 768-byte sends. Only the first 05 and
the intervening Sense have matching releases. The second 05 has
no recorded status or release before capture ended. The R5 evidence
shows one entry and a return to the SIMH prompt at 004F2. Repeated
prompts on EOF are not repeated IPLs. The [offline runs](verification.md#isolated-r5-readback)
confirm a diagnostic failure before release. Status 0D combines
channel end, device end and unit exception. The preserved trace_A.log
shows ordinary CCW 04 L3 handling. In i3705_chan_T2.c 853–884 this
reads the high byte of OUT 53 with no new interrupt request. OUT 57
has 0100 clear, so Sense adds no uninitialized bit. Zero sense and
0C complete Sense without clearing the diagnostic finding. The host
reissued the same test instead of advancing to the 0108 loader.
The capture does not identify which host routine or policy chose
the retry, or order it against the CPU stop.

In read55/retry the driver explicitly checked the SIMH stop before
sending the repeat. Both 05 commands raised IN 77 mask 0008.
Only the first cleared it. The second reached the wait at
i3705_chan_T2.c 913 before payload receive and stayed there through
the four-second socket timeout. A stopped SIMH instruction loop
cannot acknowledge the request. This reproduces a stalled retry
without a second DMA or test entry under that ordering. See the
[capture map](verification.md#initest-capture-map).

### Retry and restart boundaries

scripts/host/build.sh copies the pinned R5 Hercules files/comm3705.c
over the TK4− device source. Its 05 handler (984–999) sends the
buffer once, receives one status byte and returns it. The channel
command retry in build/host/Hercules_for_TK4-_Update_08/channel.c
3185–3190 rewinds the CCW only for CE+DE+UC+SM (4E). The captured
0D (CE+DE+UX) fails that condition. Neither path explains the
intervening Sense and reissue. The issuing guest routine and retry
limit remain unidentified. A host channel program and guest IOS/VTAM
execution trace would distinguish error recovery from loader policy.

SY27-0107-6 volume 2, 9-380 explicitly requires reissue after Halt
I/O during Write IPL. The capture does not establish Halt I/O.
Volume 1, 6-960 (PDF 185) shows a distinct channel IPL request among
phase 1 triggers. Phase 1 clears HARD STOP and PROGRAM STOP and
leads to ROS reload. Page 190 specifically preserves Type 2 state
on non-power-on IPL and describes bootstrap handling of a pending
Write IPL. The panel RESET switch fully resets adapters and requires
IPL. Volume 2, 9-330 describes 05 as requesting L3. No evidence
here equates a repeated 05 with the phase 1 trigger or proves it
restarts a stopped CCU. The controlled retry tests one ordering only.

### YES section D and the inter-section wait

Fresh isolated runs under build/host, each with a separate copy of
the stopped YES profile, extended the same 0C path. The table lists
the last transmitted reply and the next header captured without reply.
All released commands through this boundary had status 0C and zero
guest residual. Tag sockets remained silent.

| Directory | Last reply | Next header |
|---|---|---|
| rtl-1cks3xzy | Write 1 | 03 |
| rtl-ua_zru38 | 03 | Write 2 |
| rtl-b3jtkofn | Write 2 | 03 |
| rtl-se6xjs7e | 03 | Write 3 |
| rtl-hwktsa8m | Write 3 | 03 |
| rtl-y1ow6_73 | 03 | Write 4 |
| rtl-frmche8d | Write 4 | 03 |
| rtl-z4igyuq1 | 03 | 09 count 00D0 |
| rtl-qzk5gd2d | 09 | 03 |
| rtl-r1vsfbpt | 03 | none within 12 seconds |
| rtl-rg44nre0 | 03 | 01 count 0200 from E |

The interval from the final D chained 03 reply to the E header was
12.802 seconds in rtl-rg44nre0. The bounded section D bridge allows
90 seconds here. The first 03 after Write Break completes the chain
while the controller runs its tests. The loader subsequently generates
its own CA interrupt with OUT 57 AC and services it before the next
Write. There was no tag attention in this capture.

### Live YES handoff and NO assignment

All paths below are disposable runs under build/host. The YES plan
capture rtl-0qjjos34 ended after 16634 incoming bytes at the 264-byte
09. rtl-n93dlhbw reached 16642, including the next 03 header.
rtl-00llnjbu and the final rtl-ocy9fdlq reached 17026 bytes and 71
replies with no tag traffic. The guest sent 09 count 0178 after the
final 03 completed normally. All 376 bytes match the control-program
Write Break in build/load.bus. The YES bridge stops before accepting
this next command. Use `make live-initest-yes` for another fresh guest.

The NO guest rtl-nfs9oi0g reached IST270I, 31, 09 count 0016, 03,
32 and the first Read header. `make live-assign` retains this stop.
`make live-activate` continues on the same connection. After the
original 328 bus reply bytes the native bench frames the socket choice,
Read length, data and final status for the bridge. Only the data and
status reach Hercules, separately paced. The tag socket carries 80.
rtl-_opl2jxh first exposed the changing EBCDIC time in the 39-byte
09. The live checker now passes the actual guest digits to DMA and
validates the other bytes. rtl-5z4pkdos completed the sequence through
the following 32 and received the fourth 02 header. The original
console parser rejected the two additional tag releases. Rechecking
this capture with the corrected parser verifies both tag releases,
Attention at outgoing bus offsets 436 and 483 and 156 matching reply
bytes after 328. From the project root run

    PYTHONPATH=scripts/host python3 -B -c "import live; live.check_console(live.Path('build/host/rtl-5z4pkdos/console.log'),'activate',fourth=False)"

At this stage only the software R5 console recorded IST093I N16A ACTIVE.
See [activation replay](verification.md#no-assignment-and-activation)
for the first mismatch.

### Live fourth Read, 2026-12-24

After both replays passed, the isolated NO run build/host/rtl-8cdnb3au
reported IST270I, two tag replies at 436 and 483, and 201 matching
bus reply bytes after offset 328. Hercules released the fourth Read
after 44 bytes and status 0D, then issued 51 count 0001. The bridge
stopped at that header. See build/x403/live and the disposable
console.log and wire. At that point only software R5 had reached IST093I.
The default activation checker requires the new boundary. The older
capture uses the explicit fourth=False option above.

### Live N16A activation with idle lines, 2026-12-24

After successful fast and delayed NO replay, make live-activate
uses the disposable bridge through release of Read 10. The final
run build/host/rtl-dx92cqu8 exited successfully. Its console shows
IST270I for N16A at 10.21.15, IST631I for L16A23 at 10.21.21 and
L16A20 at 10.21.22, then IST093I N16A ACTIVE at 10.21.22 between
Read 9 and the next 31. Both links failed. No terminal was attached.
R5 also reported both initial failures and subsequently activated
L16A20 with i3274. That later result remains R5-only.

The checker verifies consecutive commands through 31, 09 count
0015, 03, 32, 02 count 0FB0 and release. The six Attention bytes
80 occur at reply offsets 436, 483, 532, 581, 706 and 841. All
559 post-load bus bytes match. The last status is 0D at 1320512.
Live stops at input length 84223 at 1320533. Only offline replay
requires the later 51. The earlier rtl-otl72qwb reached the same
console and wire boundary but timed out awaiting that header.
See build/read6/live-final and negative for the clean run and
rejected missing ACTIVE, changed Attention and missing release.

### R5 line 20 retry after N16A activation

In build/host/ncp/console.log the initial L16A20 error and N16A ACTIVE
are both at 07.58.40. A later operator activation of L16A20 succeeds
at 08.01.19. In channel.pcap, 159.241628 seconds separate the Read
header at 84215 and 51 at 84223. Attention precedes 52 by 148 us,
then Read 11 starts at 84273. See build/peer11/time. The CA capture
does not timestamp the peer handshake. The untimed 3274.log confirms
line 20 connection, IML readiness and eventual drop. trace_S.log is empty.

In pinned I3705/i3705_lib.c accept raises DCD and RI. ReadSig raises
DSR with DTR and DCD, drops DSR without DTR and clears the leads on
disconnect. Offline replay assumes connection during the operator gap
and returns DSR on the next clock with DTR and carrier. The preserved
live RTL guest still ends at Read 10. Only R5 demonstrated the live
link message.

### Line 23 retry and end of capture

In build/host/ncp, console.log shows IST631I for L16A23 at
07.57.50 and IST612I ACTIVATE LINK REJECTED at 08.01.24 after
the successful L16A20 retry. 3271.log confirms a BSC connection
and eventual drop without timestamps. channel.pcap contains only
CA traffic. The 03 at 84315 precedes Attention by 1.390843 s.
The last 03 at 84442 precedes the final tag by 48.561043 s.
There is no subsequent host header in this capture.

In pinned i3705_scan_T2.c Set Mode raises DTR and requests L2
independently of DCD. PCF 2 tests DCD and DSR. The scanner waits
for svc_req_L2 to clear via IN 40 before continuing. In contrast
the panel schedules SIGALRM every 100 ms independently. Replay
compresses idle time and omits host gaps. Tick counts do not
measure elapsed R5 time. trace_S.log is empty. A stalled scanner,
lost service or late handling cannot be distinguished from these
logs. The adapter-check replay demonstrates a sufficient condition.
No new guest was started.

### Isolated R5 line 23 reproduction

The normal R5 result changes the interpretation above. In
`build/setmode/bothLOR`, the peer retry returns the captured 71 bytes
of Read 12 without losing scanner service. The second command for 23
starts **Disable**, skipping Set Mode entirely. The original guest
has no instruction log for this interval. This is a reproduction of
the reply and its cause in pinned R5, not a reconstruction of its
exact scheduling.

The scratch harness uses a copy of the pinned tree with loopback
selection, event logging and a selectable LOR correction. Run one
instance per fresh network-none container with just the scratch
directory mounted. The CPU runs the original 128K configuration
with blocking stdin, an 8 MB file bound and a 110 s outer deadline.
`play.py` opens bus then tag on loopback 37051, sends 0660 and the
captured host packets from the beginning and compares responses on
the respective sockets through the Read 12 payload. It stops before
that Read's status. No Hercules disks are involved. Both peers start
after Read 10, two seconds before 84223. The driver sleeps 2.866 s
before 84281. These are controlled timings. The 159 s gap is shortened.
The CPU comparison in RTL still ends at load release.

With FIX unset, bothLOR.log has no differences through that payload.
The initial PCF 1 on disconnected 23 gets service. On the connected
20 retry, PCF 1 sees leads 54 hex. There are 25 PCF 2 requests with
54 and one with 74, plus service at 4 and 5. R5 accepts carrier before
DSR rises. RTL's immediate DSR model takes just the two requests at
1 and 2. In R5 the last 20 request at 13:43:11.422269 is acknowledged
by IN 40 at .422833. L3 revisits the monitor at 13:43:13.668.
At 13:43:14.524469 OUT 45 queues F on 23 with L2 masked and svc clear.
The scanner publishes owner 23 at .524844 with leads 50. At .526005
L2 is unmasked and IN 40 consumes that request. The old ABAR value
alone is no indication of outstanding work. There is no intervening
PCF 1 request on 23. Interval acknowledgements at 09A12 continue
about 100 ms apart. The timer path runs at 13:43:15.668 and the
driver sends 32 about 1.346 s after 03, versus 1.391 s in the capture.

The earlier both and bothPath runs also matched the payload.
bothPause armed a delay conditional on retry PCF 1 which never fired.
Discard bothFix, whose same-container restart collided with occupied
ports. Never reuse that process for a comparison.

In a fresh container, bothCorrected sets FIX=1 for the LOR destination
test only. At 036AA carry clears and 036B4 stores 9C. On retry
03682 branches to 0368C. At 13:50:01.512991 037AC presets E8,
037CC queues PCF 1 at .513317, the scanner issues it at .513810
and L2 03742 writes F4 at .514712. PCF 2 and monitor service follow.
The first channel difference is Read 12 at payload index 23, response
suffix 635, with 44 bytes received versus 71 expected. The driver
stops on the first receive for this payload, so no complete corrected
transaction or later link result is claimed. This agrees with the
location of the connected RTL mismatch. See the
[status path](verification.md#line-23-pending-status-in-stock-r5).

### Corrected R5 terminal Read 12, 2026-12-24

The fresh network-none run in build/read12 used FIX=1 and a copy of
the instrumented executable from build/setmode. No guest disks were
mounted. play.py verified both streams from the beginning with the
same peer start and shortened host waits as bothCorrected. After the
Read header ending at bus offset 84339 it read 38 bytes, used the
big-endian length at 36–37 for the remaining six bytes and collected
one status byte separately. This framing applies to this record format.
No further command was sent. See run and both12/{events,read12}.

**44 bytes and terminal 0D** replace the stock 71 and chained 0C.
The first change is 40 in place of 50 at index 23 (suffix 635).
Relative to the preceding terminal Read 11 only indices 26 and 35
change, from 16 to 72 and 06 to 07 hex. Status is at suffix 656.
The captured chained Read at 84339 has no established counterpart
on this path. This result gives no new VTAM link message.

Each issue paired with an IN 40 with the same owner and svc set.
Times below are scanner samples in the R5 log. The LIB thread updates
DSR independently, so the exact lead transition lies between samples.

| Retry | PCF 1 | First PCF 2 | PCF 4 | PCF 5 count | Last sampled issue |
|---|---|---|---|---:|---|
| 20 | 14:38:18.008642 | .010371 | .012030 | 1 | .070729 PCF 2, leads 74 |
| 23 | 14:38:21.071254 | .073053 | .074692 | 33 | .142033 PCF 5, leads 54 |

20 had 26 PCF 2 issues at 54, including the first before monitor
entry. IN 40 at .071088 saw PCF 4 after the high DSR sample.
23 had one PCF 2 at 54. Its monitor kept returning to 2 and L2
025C2 rewrote 5. The final IN 40 at .142483 still saw PCF 2.
There is no observed high DSR issue on 23 before the driver stopped.

### Live connected retries, 2026-12-24

Run `make live-connected` for the passive experiment. The NO guest
rtl-q8_7m4v6 used its own disks and network none. start.rc waited
30 seconds after requesting N16A and five seconds between the two
link activation requests. Both carrier inputs rose at the Read 10
boundary. DSR followed each DTR. The links use simulated leads only.

| Guest time | VTAM console |
|---|---|
| 16.56.21 | IST270I N16A loaded |
| 16.56.27 | IST631I L16A23 I/O error |
| 16.56.28 | IST631I L16A20 I/O error, then IST093I N16A ACTIVE |
| 16.56.44 | IST093I L16A20 ACTIVE |
| 16.56.49 | IST093I L16A23 ACTIVE |

Both retries used 09 count 0012 and 03, then Attention, release
and 02 count 0FB0. The first used 51/52 and the second 31/32.
Both Reads ended with 44 bytes and 0D. Hercules released the lock.
No bus or tag input followed in 15 seconds of passive observation.
Verilator had stopped at release, so this window tests unsolicited
host activity only. It cannot show what a later NCP Attention would do.

**Operator-driven next command.** The separate `make live-inactivate23`
experiment in rtl-d7uky1_l repeated IST093I for N16A at 16.58.58,
L16A20 at 16.59.14 and L16A23 at 16.59.19. Read 12 released at
1337876. Eight seconds after requesting activation of 23, start.rc
requested /v net,inact,id=L16A23. At 16.59.27 IST097I accepted VARY.
The first subsequent bus header at 84339 was **51 count 0001**
with fields 60 00 after the address, 7.931841462 s after 0D.
Hercules logged the same CCW, send and eight-byte write. The bridge
only recorded it. No status, release or link inactivation is proved.
See build/live12/probe and the guest wire and console.log.

## L16A23 inactivation selection, 2026-12-24

After offline replay, the live-select23 bridge ran in fresh isolated
NO guest rtl-fn33dzhe (build/inact51/live). IST093I confirmed N16A
at 17.49.10, L16A20 at 17.49.25 and L16A23 at 17.49.30. The
operator request /v net,inact,id=L16A23 received IST097I VARY
ACCEPTED at 17.49.38. The 51 at 84339 followed terminal 0D by
7.907424378 seconds. Hercules logged Release Lock OK after 0C.

The next header arrived 96 microseconds after 0C. It was **09 count
0012** at offset 84347 with fields 60 40 after the address.
Hercules logged consecutive writes of 8 and 18 bytes. The wire
contains the entire payload at [84355,84373). The bridge observed
for 15 seconds after selection and never answered 09. No release
for 09 or VTAM confirmation of L16A23 becoming inactive was seen.
The earlier live-inactivate23 target still stops before 51.

## L16A23 INACT write, 2026-12-24

After all four offline runs passed, the live-write23 bridge ran in
fresh network-isolated NO guest rtl-0kscvo75. See build/inact09/live
and the guest wire and console.log. IST093I confirmed N16A at
18.32.36, L16A20 at 18.32.52 and L16A23 at 18.32.57. L2 IN 40
returned 0840 twice then 0846 twice. Both lines returned 4020 then
4A20 on IN 44 with simulated DSR high. Terminal Read 12 released at
1337856. VARY INACT L16A23 received IST097I at 18.33.05.

51 released at 1338052. The 09 payload matched rtl-fn33dzhe byte
for byte. Hercules logged writes of 8 and 18 bytes and Release Lock
OK after status 0C at RTL clock 1340231 (release 1340232).
The next bus header arrived 98.625 microseconds after that status.
At [84373,84381) it contains **03 count 0001**, fields 00 40 after
the address. Hercules logged CCW 03, send and eight-byte write.
The bridge observed it without replying. No 03 release or VTAM
confirmation of L16A23 inactivation appeared in the 15-second window.
Copies missing the 09 release or changing the payload or next count
failed validation (build/inact09/negative).

## L16A23 INACT 03 and Attention, 2026-12-24

After the four [offline checks](verification.md#l16a23-inact-03-from-load-2026-12-24),
the live-noop23 bridge ran in fresh network-isolated NO guest
rtl-1i8eej8c. Preserve its wire and console.log and build/inact03/live.
IST093I confirmed N16A at 18.42.45, L16A20 at 18.43.01 and L16A23
at 18.43.06. Both simulated lines showed high DSR during activation.
Read 12 ended with 0D. VARY INACT L16A23 received IST097I at 18.43.14.

After 51 and 09 released with 0C, Hercules sent 03 count 0001.
RTL returned 0C at 1340233 and released at 1340234. L2 read 0846
at 1342587 and 41FE at 1342593 with DSR low on 23. The ninth tag
was 80 at bus reply offset 988. Hercules logged bus release, ATTN
received 80, device idle, Attention raised with rc=0 and tag release.
The next header arrived 190.083 microseconds after the tag. It was
**52 count 0001** at [84381,84389), fields 60 00 after the address.
Hercules logged CCW, send and eight-byte write. The bridge left it
unanswered. No 52 release or VTAM confirmation of inactivation
appeared during the 15-second observation. IST097I confirms acceptance only.

## L16A23 INACT 52, 2026-12-24

After [offline verification](verification.md#l16a23-inact-52-from-load-2026-12-24),
the live-select52 bridge ran in fresh network-isolated NO guest
rtl-o2fm0ro1. Preserve its console.log and wire and build/inact52/live.
IST093I confirmed N16A at 18.51.10, L16A20 at 18.51.26 and L16A23
at 18.51.31. Terminal Read 12 released at 1337864 with 44 bytes
and 0D. VARY INACT L16A23 received IST097I at 18.51.39.

After 51, 09 and 03 released with 0C, L2 read 0846 at 1342622
and 41FE at 1342628 with DSR low on 23. Attention 80 released
at 1362689. Hercules raised Attention with rc=0 and released the tag.
RTL accepted 52 at 1362708, returned 0C at 1363364 and released
at 1363365. Hercules logged bus release. Live clocks differ from
the offline run.

The next header arrived 124.208 microseconds after the 0C on the
wire. It was **02 count 0FB0** at [84389,84397), fields 60 40.
Hercules logged CCW, send and eight-byte write. This Read follows
the INACT 52. The bridge left it unanswered. No Read release or
VTAM confirmation of inactivation appeared in the 15-second window.
IST097I confirms acceptance only. Removing the 52 release, changing
its status or altering the next count failed validation on copies.

## L16A23 inactive, 2026-12-24

After [four offline runs](verification.md#l16a23-inact-read-from-load-2026-12-24),
the live-read02 bridge ran in fresh network-isolated INITEST=NO guest
rtl-9zys6fvx with simulated leads. Preserve console.log, wire and
build/inact02/live. IST093I confirmed N16A at 19.20.13, L16A20 at
19.20.29 and L16A23 at 19.20.34. At 19.20.42 VTAM accepted VARY
INACT L16A23 with IST097I. After 51, 09 and 03, L2 read 0846 at
1342587 and 41FE at 1342593 with line 23 DSR low. Hercules raised
Attention 80 with rc=0 and released the tag.

52 released with 0C at 1363357. The actual 02 count 0FB0 arrived
91.250 microseconds after that status on the wire. The simulation
accepted it at 1363357, sent 44 bytes followed by 0D at 1363588
and released at 1363589. Hercules logged Release Lock OK followed
by **IST105I L16A23 NODE NOW INACTIVE** at 19.20.42. No further
host input arrived in 15 seconds. Offset 84397 is the end of input.

The final console validator passed on this preserved capture.
Removing IST105I or the final release, changing a data byte or
changing status failed on copies (build/inact02/check).

## L16A23 ACT after IST105I, 2026-12-24

The observation run (live-reactivate23, rtl-9pl99qj7) reached
IST105I at 19.31.53. The gated ACT received IST097I at 19.32.00
and Hercules sent 31 count 0001 at [84397,84405). No reply was
sent to that selection. See build/react23/capture.

After offline verification, a fresh NO guest (live-act31,
rtl-pc0j1p7q) reported IST093I for N16A at 19.34.50, L16A20 at
19.35.06 and L16A23 at 19.35.12. IST105I followed INACT at
19.35.20. The second ACT received IST097I at 19.35.26. The live
simulation accepted 31 at 1363630, returned 0C at 1363801 and
released at 1363802. Hercules logged Release Lock OK, then sent
09 count 0012 at [84405,84413) and all 18 bytes at [84413,84431).
This write is unanswered. IST097I confirms acceptance only.
See build/react23/live and the guest console.log and wire.

## L16A23 ACT Write, 2026-12-24

After all four offline runs passed, the bounded act09 bridge ran
in fresh network-none NO guest rtl-as8o0t6w. IST093I appeared for
N16A at 20.26.37, L16A20 at 20.26.53 and L16A23 at 20.26.58.
L2 read owners 0840 and 0846 respectively, each with IN 44 values
4020 then 4A20 and DSR high. INACT produced IST105I at 20.27.06.
The second ACT received IST097I at 20.27.13.

31 released at 1363789. The live 09 at [84405,84431) was accepted
that cycle, returned 0C at 1364649 and released at 1364650. Hercules
logged Release Lock OK and sent 03 count 0001 at [84431,84439).
The wire ends there after the 15-second observation. No reply to
03 or second IST093I for L16A23. See build/act09/live and the
guest console.log and wire. Use `make live-act09` to repeat.

## L16A23 ACT 03 and Attention, 2026-12-24

After the four offline checks passed, the bounded bridge ran in
fresh network-isolated NO guest rtl-grssypdw with simulated leads.
See build/act03/live and the guest's console.log and wire. Repeat
with `make live-act03`.

The guest logged IST093I for N16A at 21.07.18, L16A20 at 21.07.35
and L16A23 at 21.07.40. INACT reached IST105I at 21.07.48 and
the following ACT received IST097I at 21.07.55. ACT 31 and 09
released at live clocks 1363789 and 1364650. The simulator accepted
03 at 1364650, returned 0C at 1364651 and released at 1364652.
Attention 80 followed at 1371392 and released at 1371393. These
live clocks are 14 earlier than the immediate offline ACT results.

Hercules logged the bus release, ATTN received 80, rc=0 and tag
release in order. The tenth tag followed 1037 total bus reply bytes.
The only following input was 32 count 0001, flags 60/00, at
[84439,84447). Hercules sent eight bytes. No reply or second
IST093I for L16A23 was observed.

## L16A23 ACT 32, 2026-12-24

After replay passed, the live-act32 bridge ran on isolated NO
copy build/host/rtl-29zu8n57. Preserve its wire and console.log
with build/act32/live. Guest times for IST093I were 22.08.48
(N16A), 22.09.04 (L16A20) and 22.09.09 (L16A23).
IST105I for L16A23 followed at 22.09.17 and IST097I accepted
the new ACT at 22.09.24. There was no second L16A23 IST093I.

After the tenth Attention release, device 0660 logged CCW 32
count 0001, send, eight bytes and Release Lock OK. Live RTL
accepted at 1371425, returned 0C at 1372077 and released at
1372078 with control 3000. The next CCW was 02 count 0FB0,
sent as eight bytes at [84447,84455). The bridge observed for
15 seconds without answering it. Use this guest's header only.
Keep the stock chained Read and outage trace separate.

The validator rejected eight changed copies covering bus status,
Attention, CCW send, both releases and three VTAM events.
See build/act32/live-negative.

## L16A23 reactivated, 2026-12-24

After all four offline runs passed, the live-act02 bridge used
a fresh network-isolated INITEST=NO copy, rtl-ys8jepcc. Preserve
build/host/rtl-ys8jepcc/{wire,console.log} and build/act02/live.
The guest logged IST093I for N16A at 22.43.45, L16A20 at 22.44.01
and L16A23 at 22.44.06. INACT reached IST105I at 22.44.14.
At 22.44.21 VTAM accepted ACT with IST097I. Device 0660 serviced
31, 09, 03, Attention and 32 before sending 02 count 0FB0.

Live RTL accepted the eight-byte Read at clock 1372079, delivered
44 bytes and status 0D at 1372310, and released at 1372311.
Hercules logged Release Lock OK before the second IST093I L16A23
ACTIVE at 22.44.21. This confirms reactivation with simulated
leads. No bus or tag input followed in 15 seconds. Offset 84455
is the end of input. There is no next header to replay.

The validator rejected ten altered copies covering payload, status,
Read opcode, Attention, CCW send, both releases, IST105I, ACT
acceptance and the second IST093I. See build/act02/live-negative.

## SDLC station experiments, 2026-12-25

Preserve build/pu20 in full. Stock uses build/host/i3705 with the
128K configuration. The first instrumented run (ref) stalled after
the second post-LOAD 03. Both stock and the independently instrumented
detail succeeded. FIX was unset in all three. No LOR fix was applied.
Detail contains a copy of the scratch SIMH sources, GCC command, run
script, events (including IN/OUT 40–47 and 7C), trace_S.log, start.rc,
console.log, capture and all.pcap. The file final is the timestamped
payload index in UTC, including per-socket TCP sequence offsets.
The pcap is authoritative for fragmentation and tags. Console times
are one hour ahead. No installation jobs were used.

To repeat detail from the preserved lab, choose an unused directory.
Check docker ps for a stopped reference guest before copying. The
following example stops if any lab guest is running.

```bash
set -eu
running=$(docker ps --format '{{.Image}}')
if echo "$running" | grep -q ibm3705-host; then exit 1; fi
d=$(mktemp -d "$PWD/build/pu20/detail-next-XXXXXXXX")
cp -R build/host/ncp/{mvs.cnf,dasd} "$d/"
cp -R build/pu20/detail/{src,i3271,i3274,r5.cnf,start.rc,run} "$d/"
mkdir "$d"/{jcl,prt,log,pch}
touch "$d/jcl/dummy"
docker run --rm --network none -v "$d:/lab" -v "$PWD/build/host/install:/work/install:ro" -w /lab ibm3705-host:24.04 timeout 170 bash run
python3 build/pu20/dump.py "$d/all.pcap" >"$d/final"
```

For stock, omit src, use build/pu20/stock/{i3705,start.rc,run}
in the new directory in place of the detail build and command files.
Start R5 first, both peers two seconds later, then Hercules. In stock,
IST093I N16A at 22.57.28 preceded DISPLAY L16A20 STATUS ACT.
P16A20A VARY generated 51, 09 count 0012, 03, Attention, 52 and
02 at bus offsets 84207 through 84265 exclusive. The Write body was
`1e0080000800000600080b80000102018006`. After the 44-byte response,
the first line traffic at 21:57:46.813619 UTC was C1 93, answered by
C1 73. Three RR 11 exchanges surrounded the next Attention, 32 and
47-byte Read. The following 31/09/03 delivered ACTPU. NCP sent
I control 00 and RR 11 together, received I 30, then raised Attention
for 52 and a 61-byte Read. IST093I P16A20A followed. ACTLU at
local addresses 2 and 3 produced I 22 and 44 with RR 31 and 51,
responses 52 and 74 and then RR 71 polling. Both LUs reached ACTIVE
without a connected display.

In detail, 23:22:37.156141 UTC OUT 45 E598 at 02162 preceded
PCF 9 owner 20 with leads FC at .295123. IN 40 returned 0840 at
.295255. The six PDF bytes were 7E C1 93 47 0F 7E, followed by
PCF C and monitor 5. The 3274 received this record on 37520 at
.306767 and answered at .316268. In i3705_defs.h FC includes
CTS 80, DSR 20, DCD 10, RTS 08 and DTR 04. F4 after turnaround
clears RTS. These are R5 internal leads. Its TCP records carry
literal flags and a fixed 47 0F trailer. See i3274_cc.c's search
for 47 0F 7E and the fixed IN 7C in i3705_cpu.c.

Detail also reached IST093I P16A23A at 00.23.02 and T16A23A1 at
00.23.08. The first BSC traffic at 23:23:08.702330 UTC on 37523
was 32 32 37 FF, then 32 32 40 40 7F 7F 2D FF and the 3271
answered 32 32 37 FF. General polls recurred about two seconds
apart alongside SDLC. The installed GPOLL and POLL fields are
40407F7F and 40404040. These records establish R5 general polling
only. No terminal-specific poll, transparency or block check is inferred.

## Live station branches, 2026-12-25

Use one guest at a time. Run the following targets individually from
the project root with the preserved private lab. Each live target
boots fresh INITEST=NO copies with network none. The PU script is
written only after IST093I for N16A and both links. Subsequent VARY
commands depend on the preceding node becoming active. See start.rc,
station.rc, lu1.rc, lu2.rc and cluster.rc in the applicable directory.
Offsets below exclude tag traffic. Each row starts again at LOAD.

| Command | build/host guest | Last verified event |
| --- | --- | --- |
| make live-pu20 | rtl-giqfldgk | 51 at 84339 left unanswered |
| make live-pu-read | rtl-8340ktqs | 44-byte Read through 84397 |
| make live-contact20 | rtl-6w0ndv5z | SNRM, UA, RR and 47-byte Read to 84413, next 31 held |
| make live-actpu | rtl-l9scpfq0 | 61-byte Read to 84475, IST093I P16A20A |
| make live-lus | rtl-c3cm_zjp | IST093I T16A20A1 and T16A20A2, 84587 |
| make live-bsc23 | rtl-p5aq3z1e | IST093I P16A23A and T16A23A1, 84748 |

Read wire for nanosecond host timestamps, console.log for VTAM and
comm3705, station-wire for paired R5 transport records and simulation.log
in LU runs for CCU clocks. The two ACTLU Reads in the LU run released
at 21354993 and 28854997, 65 bytes each, 0D, control 2000. All 41
exchanges involved the pinned i3274. Neither LU needed a display.
In the BSC guest the cluster request and terminal request used
51/09(22)/03, 31/09(23)/03, 32/02/02, 51/09(20)/03. The two Reads
belong to this new sequence. The integrated RTL stops at clock
28868467 after level 3 selects 0846 at 0398A, writes SDF 003,
SCF/PDF EEAA and LCD C PCF 8 at 0399A. The 023 interface has
simulated leads only. No live 3271 traffic is implied by IST093I.
The final 15 seconds monitor guest sockets with the simulator stopped.

For the R5 keyboard experiment use the detail reproduction procedure
above with a new directory and copy the following in place of its
detail files before starting Docker.

```sh
cp build/pu20/enter/{i3705,i3271,i3274,r5.cnf,start.rc,terminal20.py,run} "$d/"
```

With a display present the ACTLU response changes RU byte 10 from
01 to 03. After T16A20A1 ACTIVE, Enter (7D4040 FFEF) produces I 54
in response to RR 51. The next RR 71 gets RR **51** because each end
acknowledges the other direction independently. Echoing 71 here in
an experimental offline peer caused a second queued report and Read
status 0C. The reference guest answers the input with two Writes,
17 and 43 bytes. NCP sends I 64, I 66 and RR 71 together. The 3274
returns I 96, then RR 91 polling follows. terminal.bin holds the
39-byte connection record and a 32-byte UNSUPPORTED FUNCTION screen.
This exercises a negative application response without a logon.

`make live-enter` reproduced the keyboard experiment in rtl-blv7hnml.
The i3274 negotiated IBM-3278-2, binary and EOR over loopback. The
test sent Enter after IST093I T16A20A1. The input and response Reads
released at 26354954 and 33854984 through offsets 84547 and 84671.
The 48 exchanges in station-wire include the input and both screen
frames. The live validator compares both terminal records, the channel
responses, Attention offsets, CCWs and releases. Recheck the screen with
`cmp build/host/rtl-blv7hnml/terminal.bin build/pu20/enter/terminal.bin`.

## Concurrent 3271 and 3274 experiment

In the separate build/pu20/both prototype, guest rtl-ieldeq1a
reported IST093I for all eight nodes from N16A through T16A23A1.
The observed last host offset remained 84748. With both actual R5
peers attached, NCP transmitted EOT, then GPOLL twice. The bridge
removed lead AA before forwarding each record. i3271 returned
323237FF twice. The first reply was clocked back into the scanner.
The second was verified at the socket and the experiment stopped
before shifting it back. Between polls the simulation recorded
108 RR 71 exchanges with i3274 and 22 interval services with no
further channel status. Spacing was 54,777,771 clocks or 2.191111
simulated seconds. These results cover GPOLL and turnaround with no
powered 3277. Block check, transparent data, terminal-specific
polls and error recovery remain open. See the [reproduction steps](verification.md#two-line-prototype-outside-the-fpga-source-set).
Revalidate with `python3 -B scripts/host/check_dual.py build/host/rtl-ieldeq1a`.

## SDLC TSO reference, 2026-12-25

Keep both private guests. The first, build/tso20-8Vp6xj6x, ran the
measured CLEAR and SYSREQ without answering the subsequent Query.
The second, build/tso20-IUaoBmdC, reached IKJ56700A ENTER USERID -.
Neither entered credentials. TCAS reported IKT007I and the console
showed ATSO and T16A20A1 active. No configuration edits were required.

To repeat in Bash on the lab host, check that no reference or live
guest owns the lab. Run from the repository root.

```bash
set -eu
running=$(docker ps --format '{{.Image}}')
if echo "$running" | grep -q ibm3705-host; then exit 1; fi
d=$(mktemp -d "$PWD/build/tso20-XXXXXXXX")
echo "$d"
cp -R build/host/ncp/{mvs.cnf,dasd} "$d/"
cp build/pu20/enter/{i3705,i3274,i3271,r5.cnf,start.rc} "$d/"
cp scripts/host/{terminal20,tso20}.py "$d/"
mkdir "$d"/{jcl,prt,log,pch}
touch "$d/jcl/dummy"
echo 'from tso20 import reference
reference()' > "$d/keyboard.py"
sed -e 's/python3 terminal20.py/python3 keyboard.py/' -e 's/time.sleep(120)/time.sleep(145)/' build/pu20/enter/run > "$d/run"
docker run --rm --network none -v "$d:/lab" -v "$PWD/build/host/install:/work/install:ro" -w /lab ibm3705-host:24.04 timeout 170 bash run
python3 -B scripts/host/tso20.py "$d/terminal.bin"
```

This wrapper uses the 64 MB per-file limit and captures all loopback
TCP. It is exclusively for the public application request through the
userid prompt. Stop before credential entry. Channel dumps, controller
and scanner logs, console tracing, wire, terminal records and simulation
logs can all expose typed data. Keep the existing guests private.

The s3270 3.6ga9 loopback measurements in the first guest directory
(`keys`, `query`) used non-TN3270E model 2 with aidWait cleared.
The emulator identified itself as IBM-3278-2-E. The lab Python client
used the previously proven IBM-3278-2 negotiation on port 32741.
RESET unlocked locally. CLEAR sent 6D FF EF and cleared the protected
connection display. RESET and 35 characters of typing were local on
the unformatted screen. SYSREQ sent 01 6C 61 02, the CP037 command,
and FF EF. No cursor bytes or Telnet interrupt. The R5 I327x/i3270_tn.c
input loop handles EOR, doubled FF and interrupt separately.

In the second capture use TCP ports 46958/32741 for the terminal,
48116/37520 for the line, 41258/37051 for the bus and 41270/37051 for
Attention. Correlate all.pcap with console.log and the scanner log
trace_S.log. The first 31 client bytes negotiate terminal type, EOR
and binary. CLEAR and SYSREQ begin at 31 and 34. On the line they
are I 54 and I 76 with TH 2E0000020001 and 2E0000020002, RH 038020.
NCP returns 938000 responses. The first BIND names TSO and receives
EB800031. SDT, CLEAR (session control A1), UNBIND and NOTIFY follow.
A second BIND names TSO0001. The SSCP message UNSUPPORTED FUNCTION
has destination LU 02 and origin 00, distinct from application traffic
from 01. It arrives even on this successful application selection.
The exact USS rejection behind the earlier empty Enter remains open.

The terminal records occupy offsets 0, 39, 71, 84 and 92. The fourth
is F3 00 05 01 FF 02 FF EF. The pinned controller sends the partition
FF undoubled. s3270 gave no response to these raw bytes and produced a
166-byte framed Query Reply when that FF was doubled. The bounded
client recognizes this exact Query and returns the measured response.
It appears as I BC, then I EA carries the 44-byte framed prompt.
The 24 by 80 display has fields at 1919, 0 and 25 and cursor 80.
Authentication, READY, TIME and LOGOFF are separate outstanding tests.

### Live RTL userid prompt

`make live-tso20` runs the deterministic prerequisites and then
`python3 -B scripts/host/live.py tso20`. Use a free lab and the same
two preserved captures. The successful guest build/host/rtl-34kudq29
used the latter command after both strict replays. Hercules reported
IST093I for N16A at 14.40.38, L16A20 at 14.40.53, P16A20A at 14.41.14
and T16A20A1 at 14.41.31. Compare the records directly.

```bash
l=build/host/rtl-34kudq29
cmp "$l/terminal.bin" build/tso20-IUaoBmdC/terminal.bin
python3 -B scripts/host/tso20.py "$l/terminal.bin"
grep -E '7ec1(54|76|bc|ea)' "$l/station-wire"
grep -E 'verified ACTLU|status [cd] incwar|TSO release' "$l/simulation.log" | tail -65
```

All 136 bytes matched. station-wire has 113 controller exchanges.
In simulation.log the 42-byte CLEAR and 80-byte SYSREQ Reads have
status 0D at clocks 26354950 and 33855061. The paired NOTIFY and
BIND reports finish with 0C at 61355074 then 0D at 61355301.
The two acknowledgements for SDT and SSCP have 0C at 68855104
and 0D at 68855329. The Query Reply reaches the host at 86355426.
The prompt acknowledgement has 0D at 93855026 and release at
93855027. The bridge verified CCW order, payload lengths, Attention
positions and releases, then observed 15 seconds without host input.
This observation occurs after simulation exits. No user ID was sent.
The guest is a preserved test result, not a running session.

The documented Python wrapper also reproduced all 136 bytes in
build/tso20-PF1djihT, with keyboard.py exit status zero and no packets
dropped by the kernel. Preserve this independent guest.

## BSC terminal reference, 2026-12-25

Use the preserved lab only. From the repository root, with no other
Hercules guest running, issue one of these at a time. Each launcher
creates a fresh clone of the INITEST=NO disks, mounts the toolchain
read-only and uses Docker with network disabled. No installation jobs
or authentication are involved.

```bash
d=$PWD/build/bsc23-AxblDHBS
bash "$d/slow" "$d/late"
bash "$d/slow" "$d/key"
bash "$d/detail2" "$d/attention"
```

The last command reproduces the successful prompt procedure. The
instrumented detail copy traces additional channel registers through
5F. FIX remains unset, including at the known LOR discrepancy at
036AA. Start i3705, then i3274 and i3271 two seconds later, then the
TN3270 client and Hercules. Allow VTAM to start before activating
N16A. The 38-second pause was occasionally too short, producing
IEE341I or incomplete activation. The retries use 68 seconds.
Display L16A23 and check STATUS ACT. VARY P16A23A then T16A23A1
six seconds later. Require both IST093I messages.

The early client (bsc23-AxblDHBS) and delayed connection after
activation (bsc23-9Va5k3Pq) displayed only the local controller
banner. Neither produced the automatic NETSOL welcome predicted by
the README in the observed window. An empty Enter in bsc23-7ly32ggQ
produced INPUT NOT RECOGNIZED on row four, cursor zero. The 3271
received the keyboard record 7D4040 and returned a general poll STX
block with address 4040, ETX and check bytes 6776. NCP sent ACK1,
received EOT and reported the input via Attention, 52 and Read.
The 31, 09 (58 bytes), 03 sequence supplied the screen. Selection
60604040 received ACK0. The ESC-prefixed STX block ended E5AC FF,
followed by ACK1, EOT and further polling. See the connected RTL
guest build/host/rtl-3t7jcnav. Its final Read released at 84862.
The TN3270 bytes matched R5 and the interval after the first EOT
included 34 SDLC RR exchanges and seven interval services.

The installed BSPLIN01 has both TSO and LOGON entries. Bare LOGON
(bsc23-tcND85TB), TSO (bsc23-M3U5qc3o) and LOGON APPLID(TSO)
(bsc23-EB31Xydd) reached IKT00405I with three asterisks. Empty Enter
and CLEAR repeated recovery. PA2 also repeated recovery, while PA1
reached the TSO command line. The successful guest was
build/bsc23-ahZCshZ9. Its three TN3270 records, including EOR, were

```
7d40c5d3d6c7d6d5ffef
6cffef
7dc2e511c260d3d6c7d6d5ffef
```

Send bare LOGON with Enter, press PA1 at IKT00405I, wait for LOGON
and keyboard unlock at cursor 160, then enter bare LOGON again.
The last screen contains IKJ56700A ENTER USERID - at position 1,
cursor 80 and fields at 1919, 0 and 25. Stop there. No SYSREQ,
user ID or password was supplied. The client transmits no more data.
Decode every record with the following commands. Unprinted rows are
blank. Offsets in dump.py are per TCP direction.

```bash
g=build/bsc23-ahZCshZ9
python3 -B scripts/host/tso20.py "$g/terminal.bin"
out=$(mktemp build/bsc-wire-XXXXXXXX)
python3 build/pu20/dump.py "$g/all.pcap" >"$out"
python3 -B scripts/host/bsc23.py "$out"
```

### Live 023 userid prompt

The fresh INITEST=NO guest `build/host/rtl-utb5zha8` reached IST093I
for N16A at 19.27.37, L16A20 at 19.27.52, L16A23 at 19.27.57,
P16A20A at 19.28.13, T16A20A1 at 19.28.30, T16A20A2 at 19.28.45,
P16A23A at 19.28.56 and T16A23A1 at 19.29.02. The terminal reached
IKJ56700A ENTER USERID - and stopped before credentials. Both complete
terminal streams are 213 bytes. The live client sent 26 bytes after
negotiation, identical to the three recorded keys. The controller
sent the prompt to the TN3270 socket. No display was synthesized by
the client. See terminal.bin, keys, bsc-wire, station-wire, wire,
console.log and simulation.log. The live channel released at offset
85710 after 113862128 clocks. Another 15 wall seconds of socket
observation yielded no further command. The simulator had stopped at
release, so this observation does not measure another 15 simulated seconds.

From the first BSC EOT through release the live 3274 exchanged 166
RR pairs and NCP serviced 34 interval ticks. Eight RR pairs and two
timer services followed the last BSC transmission. All 40 BSC serial
records matched the bridge. General poll, station selection, ACK0,
STX/ETX, ACK1, DLE and EOT were observed. No specific poll, SOH,
ETB, NAK, WACK, RVI or transparent text was required in this run.
The real TCP peer supplies every response. Idle poll count and wall
timing differ from R5. The live bridge records application bytes after
negotiation. Use the reference pcap for the full Telnet negotiation.

```bash
python3 -B scripts/host/check_bsc23.py build/host/rtl-utb5zha8
python3 -B scripts/host/tso20.py build/host/rtl-utb5zha8/terminal.bin
cmp build/bsc23-ahZCshZ9/terminal.bin build/host/rtl-utb5zha8/terminal.bin
```

## Saved 023 audit and offline peer limits, 2026-12-27

The three checks above still apply. The saved rtl-utb5zha8 run passed
check_bsc23.py, including the three recorded keyboard actions, 40
wire turns, 166 RR pairs, 34 timer services and IKJ56700A at 85710.
Both 213-byte files have the SHA-256 recorded in verification.md.
See build/bsc-study-vcQxbplh/{recheck,hashes}. The original guest
and bsc23-ahZCshZ9 remained stopped. No new guest or CCW capture
was needed. Keep stock R5 LOR at 036AA and never enter credentials.

[IBM GA27-2749-10, remote BSC operations](https://www.bitsavers.org/pdf/ibm/3270/GA27-2749-10_3270_Information_Display_System_Component_Description_Feb80.pdf#page=179)
specifies retransmission of the preceding text block on NAK. In the
pinned R5 I327x/i3271_cc.c lines 200–204 the incoming NAK path sets
BSCrlen to zero and logs the event. It does not retransmit that block.
The [offline peer](verification.md#bsc-response-variants-2026-12-27)
keeps the original input available for retry. This is separate from
the saved live terminal experiment. The unselected transparent
monitor is also a standalone test, with no change to i3271 or the
live bridge. The 200 ms divergence is an offline Read payload
difference. No new live chain is approved by that result.
