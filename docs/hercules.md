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
