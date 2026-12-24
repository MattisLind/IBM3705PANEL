# Original 3705 diagnostics

The installed Initial Test has passed through both sections and the
control-program handoff on the 256 KiB model. See [completion](#extended-storage-completion)
and [verification](verification.md#extended-yes-from-load). The earlier
prefix experiments below record how this path was established.

## Adapter diagnostics before NCP

Run `make check-adapters` for the public pre-NCP register program.
It enters from LOAD through ROS, transfers a small synthetic program
by IPL and checks 33 CPU register reads. It writes FFFF, 0000, AAAA
and 5555 to INCWAR and OUTCWAR and reads both back. It enters test
mode, selects BAR 0840, 08BE, 0841, 083E and 08C0 and issues 4206
at 43. It checks IN 7D before and after clearing the program check,
with CSB1 absent then present on a fresh LOAD. Fast runs take 2700
clocks each. Delayed runs take 8808 and 8518. `make check` also
exercises CA selection and PCI reset directly. These are synthetic
probes of the implemented subset. They cannot establish a full IFT pass.

IBM supplies a separate Internal Functional Test (IFT) path. See
[D99-3705D-06](../build/diagnostics/D99-3705D-06_Mar1980.pdf)
§§3.2.2–3.3, printed pages 3.5–3.10, and
[D99-3705E-09](../build/diagnostics/D99-3705E-09_Nov1982.pdf)
chapters 4 and 6.1. Use OLTEP or OLTSEP with T3705A, a matching
configuration data set (CDS) and OLTLIB. After the optional Initial
Test, load X3705ACA (Diagnostic Control Module) instead of NCP.
The DCM accepts a panel request, then CE sense options at FFFF/8002.
The host supplies requested modules in response to controller Reads.
Retain all segments of each section. The final letter advances from A
for additional segments.

| Function | First segments | Panel request |
|---|---|---|
| Type 2 CA | X3705EAA, X3705EBA | P4RR |
| Type 2 scanner | X3705GAA, GBA, GCA, GDA, GEA, GFA, GGA (all X3705 prefix) | P6RR |
| Panel line test | X3705KAA, X3705KBA | Separate procedure in chapter 5 |

P selects the adapter and RR the routine. Zero selects all in either
field. Start with automatic routines. X401 checks level 3 interrupt
and selection, X402 diagnostic mode and X405/406 CW address registers.
The full CA test needs internal bus/tag wrap. Scanner X602 checks the
CDS at 00F00, including oscillator, LIB and line set configuration.
X603 tests I/O, X605 ABAR, X627 needs line hardware and level 2 service.
DCM panel input, scanner service and line timing remain open.
D99-3705C and D99-3700C describe additional online tests.

`python3 -B scripts/host/ift_inventory.py build/host/rtl-5z4pkdos`
scanned 29 disposable CCKD volumes for EBCDIC names. See
build/service/ift-inventory. OLTEP and OLTLIB strings occur, as do
the SSP loader and Initial Test names. There were no T3705A,
X3705ACA, X3705EAA/EBA or X3705Gxx test member hits. Name matches
alone cannot establish that an executive or library is usable.
Locate compatible IBM diagnostic distribution media and verify the
CDS and module inventory before attempting the original tests.
Switching INITEST to YES alone runs only the installed Initial Test.

## Local library

Open [the local catalog](../build/diagnostics/README.md) in this workspace.
The ignored directory build/diagnostics contains the entire
[Bitsavers 3704/3705 directory](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/)
and [SC30-3348-0](https://vtda.org/docs/computing/IBM/Mainframe/SysSoft/DataComm/SC30-3348-0_NCP-SSPGenerationLoadingGuide_May86.pdf).
The PDFs retain the source filenames. urls.tsv and SHA256SUMS record
retrieval locations and local hashes. These are integrity checks for
our copies. No publisher checksum was available. From that directory run
`shasum -a 256 -c SHA256SUMS`, `python3 pages.py D99-3705D 17 18`
or `python3 pages.py D99-3705D 'X3705AEA'`. Page numbers in commands
are one-based PDF pages. Inspect scans when reading bit fields and tables.

The [R5 repository](https://github.com/snhstq/IBM3705_R5.git) is already
cloned at build/r5, commit 73994e8d6b1dd3b20903a7cb4da9fbeb70b84ea4.
No checkout update was needed. The indexed [development discussion](https://groups.io/g/ibm-big-iron-networking/topics?after=1638954607018607043&page=3)
describes assembling miniROS from an IBM listing, adding Type 2 support,
implementing 18-bit addressing for E and running the diagnostic at
level 1 before adding the other levels. Direct download returned a
browser challenge. This history concerns an earlier emulator configuration.
It does not establish a pass for this R5 build or for the FPGA.

## What the manuals explain

[D99-3705D-06](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/D99-3705D-06_Mar1980.pdf)
gives the following checkpoints.

| Printed page or section | Interpretation for the bench |
|---|---|
| 1.1, 1.7–1.8 | The CA loader resides at 00400. FF06 is a normal wait after a data write. Errors 0014 and 0015 identify the inbound and outbound validity tests. The loader's error table explains the old 005FA branch and 004F2 stop independently of the R5 trace. |
| §3.2.2.2, PDF 51 | X3705AAA and ABA load through different adapters. ACA is DCM. ADA and AEA are Initial Test sections 1 and 2. BAA/BBA/BCA are CCU tests and CAA/CBA are storage tests. |
| 4.1–4.3 | The test assumes ROS has exercised the bootstrap subset. It checks instruction decoding, ALU and C/Z through levels 1–5, and checks storage using address-dependent patterns. Level 1 returns before loading NCP or DCM. |
| 4.5–4.6 | Preserve the first stop's level, IAR, C/Z and registers before START. For a programmed stop the OUT address is saved IAR minus two. Capture displays separately because START can expose another code. |
| Appendix C, C.1 and PDF 181 | Early storage testing limits the address to 64 KiB. Later checks include 256 KiB wrap. This does not justify selecting D or E solely by memory size. |

SC30-3348-0, MVS loading chapter (PDF 62), describes the loader utility
advancing to NCP on success and IFL004I on failure. This is a utility
message, not a required VTAM console string. Record the actual handoff
and absence of failure stops before claiming success. The YES guest
[CSW and Write](verification.md#yes-continuation) prove only a prefix.

## Distribution media and captured bytes

Only a copy of build/r5/Hercules files/ncpssp.3350 was used. The four
SYS1 library inventories are in media/*.members. SSPLIB contains
IFL3705A/B/D/E, IFLOADRN, IFLLD1P2 (digit one) and IFLLD2P2.
IFLLDIP2 with the letter I was absent. The IFLLD members identify
CXWMINI2 and CXWMAXI2. Keep these separate from the diagnostic loaders.
No additional requested member was found in OBJ3705, NCPOBJ1 or NCPLOAD.

media/SSPLIB.ifl* without a suffix are byte streams from dasdcat.
records.py independently decompresses the distribution CKD tracks and
matches those streams through the zero-length record. The .blocks files
give cylinder, head, record and length in decimal. The retained CKD copy
preserves keys, directory and record boundaries. Run `python3 records.py`
then `python3 analyze.py` here in build/diagnostics. The latter uses
the private rtl-q460j4iv wire log. Offsets below are decimal, addresses hex.

* In B, the last 768-byte record starts at member offset 350. It also
  occurs at offset 403 in E. Only bytes 6–7 differ from the live IPL
  (7004 on disk, 0178 on wire). Its source cannot be distinguished
  from those bytes alone. The transfer lands at 00400, entry 00404.
* The complete first Write matches D offsets 1171–1426 and 1447–1702
  concatenated. A 20-byte control record separates them. The 8800/0700
  CW places this at 00700–008FF. Neither an MVS member nor the large
  records concatenated by analyze.py are a safe preload image. D even
  contains host code in the region preceding the match. The rest of
  the load, relocation and actual diagnostic entry remain to be traced.
* E has 662 aligned 7004 patterns in the large records. This is consistent
  with the developers' description. Data, padding and unexecuted branches
  prevent interpreting that count as coverage. The section names and
  observed D transfer argue against treating D and E as exclusive variants.
  Establish exactly when E is requested by capturing further Writes.

The .lst files are linear opcode scans using the pinned R5 table.
Module listings use offsets into the selected records. live.lst uses
storage addresses before self-modification. Data can decode as opcodes.
[Initial index](initial-test.csv) maps the first eight C.1 checks to
candidate level-1 stops using the XR/LH sequence, constants and BZL
branches. check_CZ describes the check after arithmetic, not a flag
change attributed to LH. The words following the stops are not the
printed error codes. Verify the mapping dynamically before using it as
an oracle. Only the loader has a synchronized trace so far.

## Bootstrap and remaining tests

SY27-0107-6 volume 1, PDF 185–190 describes reset, ROS transfer and
level-1 execution at 00010. Phase 1 clears stops and entered/request
state, masks levels 2–5 and adapter L1 requests, and disables protection.
Channel reset depends on the trigger. Phase 2 copies 512 bytes at zero.
Phase 3 saves registers at 00780, tests the bootstrap subset and, on
the normal path, saves external 76/7D/7E starting at 00702 before CA
service. See [current model](architecture.md) for reset differences.

R5 I3705/i3705_cpu.c lines 2538–3319 embeds both ROS arrays and
LPG1/LPG2. The CA switches and IN 79 mask 0002 select local mini or
maxi. Both arrays agree through 000E7. The local maxi matches build/ros.bin.
Compare the original listings in 3705-II_ALD_CW_CX_CZ_Vol2a, PDF 12
and 38 onward. For example maxi words 0010/0012 and 0184/0186/0188
match. compare_ros.py is an OCR spot check. Duplicate and misread
addresses make its mismatches inconclusive. Neither array is authenticated
as a physical ROM dump.

GC30-3004-6 chapter 11, PDF 166–168, assigns track 0 to LPG1,
1–3 (3705-I) or 1–4 (II) to Initial Test, 6–7 to LPG2, 8 to the IFT
loader/CDS writer, 9 to DCM, 10 to configuration, 11–13 to backup
loaders and 19–76 to IFTs. R5's README credits an Amdahl 4705 diskette.
Its remote path copies 1536 bytes at zero and 8192 at memory size minus
2000 hex. It sets IN 6B mask 0800. This is a virtual loader subset.
No complete diskette or separate ACA, BAA–BCA or CAA–CBA binaries were
identified there or in the four inventories. D99-3705E-09 gives the CCU
and storage symptom indexes. Seek actual OLTEP/OLTSEP test libraries
or full maintenance diskettes before attempting those IFTs.

### Dynamic section D observations

The diagnostic reaches 00800 via LH into R0 at 00410. In 256 KiB
replay R0–R7 at that point are 00800 00020 00000 00400 00000
0C0FF 00000 0002C with C/Z 1/0, level 1 group 0. No memory deposit
or PC override is used. The four ordinary Writes and final Write
Break map to the following D offsets (decimal, inclusive).

| Payload offset on bus | Member offsets | DMA addresses |
|---:|---|---|
| 834 | 1171–1426 and 1447–1702 | 00700–008FF |
| 1362 | 1703–2214 | 00900–00AFF |
| 1890 | 2215–2470 and 2491–2746 | 00B00–00CFF |
| 2418 | 2747–3258 | 00D00–00EFF |
| 2946 | 3259–3466 | 00F00–00FCF |

The last CA residual is 0130 (512 minus 208). The corresponding
guest residual is zero. `make initest-records` checks the distribution
record offsets using the captured bytes. Section E starts again at
00700. Its first payload matches E offsets 1171–1426 and 1447–1702.

The eight 0108 checks pass in order in uninterrupted execution.
Routine 0308 exposed missing diagnostic mask handling at 00A0A.
SY27-0107-6 volume 1 sections 7-230 and 7-240 describe arming a
diagnostic register with OUT 79 and redirecting the next store to it.
The model preserves the corrected result for one-bit masks and tracks
one damaged halfword for a multiple-bit mask. On reading the damaged
address it reports both byte checks and SDR check (6400) via IN 7D.
R5 instead reports 0C00 based on the mode bit alone. OUT 77 with
4000 clears the indication. This model checks the exercised injection
path only. It cannot replace an ECC memory implementation.

`make replay-initest-d` checks displays 0108–0C08 in sequence.
The first nine use OUT 72 at 00ED0, the remaining three at 02ED0,
demonstrating execution relocated by 02000. Entry clocks are
10186/24331 fast/delayed. OUT 57 at 004A2 requests PCI, and OUT 57
at 0061E releases it at 5256055/8725917, with CW 8800/0700 ready.
These events establish the return to loading section E.

### Extended storage completion

After the D return, the guest sends 25 full E Writes and a 264-byte
Write Break, 13,064 bytes spanning 00700–03A07. The same 8800 loader
CWs step by 512. The captured bytes match the distribution record
spans reported by `python3 -B scripts/host/initest_records.py extended`.
The first E service also updates 0075E to 04. Transfer checks precede
that software change. The offline size projection in initest_plan.py
is excluded from the acceptance path.

The 256 KiB test reads 1000 from IN 70 and reaches aligned store 3FFFE.
It executes L1 through L5 in order. At the final L5 OUT 3F at 02FE8,
the group 3 IAR advances to 02FEA. The handler in level 1 recovers
02FE6 as the lagging address. There are 286 entries at 00010 during
this phase. Display 8208, the branch at 030C8 to 0046C, and subsequent
PCI service and loader rearm provide positive completion evidence.
This covers the installed YES selection and the modeled storage
diagnostic path. It leaves other diagnostic selections, scanner
operation, actual ECC hardware and physical panel operation open.


### Synthetic X402 and scanner probes, 2026-12-24

A local check for newer disk/tape images and test libraries since
build/service/ift-inventory found no new distribution. All segments
listed above remain unavailable. Neither CDS compatibility nor IBM
routine execution has been established.

D99-3705E-09 chapter 4 identifies OUT 57 bit 1.7 and IN 55 bit
0.0 for X402. GC30-3004-6 Appendix B (B-29 through B-35) defines
the registers. After IPL release, OUT 57 000D selects CA1, clears
reset and takes it offline. IN 55 returns 8021 including the existing
channel stop. OUT 58 6680 supplies bus data and parity, IN 58 gives
6688 including interface A. OUT 5B C800 raises select/hold, address
and operational out. IN 5B checks those six outbound tag positions.
OUT 57 0008 restores service and leaves IN 55/58/5B at 0021/0008/0000.
The standalone test also attempts concurrent host selection, changes
tags, resets under LOAD and exercises ordinary inbound DMA.

Only idle entry on this single adapter is modeled. Exit clears stored
lines by convention. Inbound tag responses, their timing, parity
faults, OUT 58 reset and wrap during an active transfer are open.
No initial selection handshake is claimed.

For X603/X605 the tested pair is OUT/IN 40. GC30-3004-6 B-6 and
B-8 give readback 0800 OR (address AND 03FE). The attachment base
can be read even with CSB1 absent in this model. The raw OUT value
still drives the existing negative OUT 43 probes. The first unmodeled
check in register order is IN 43 with a nonzero scanner check and
its level 1 request. Default zero cannot prove that path. No X602
configuration or X627 line service was attempted.

### X403 model boundary

D99-3705E-09 ch. 4 X403 cases 01–05 name sense, status, tags,
command and bus. GC30-3004-6 B-27–35 specifies selected CA reset
(OUT 58 mask 0001). Neither establishes what happens to selection,
wrap, validity, PCI or pending interrupts in these cases. Preserve
those latches in this idle-only experiment. Keep interface A enabled,
transfer phases inactive and CSAR extension bits tied to the pointer.
Use the existing initialization latch for sense 0200. Exercise the
writable command-reject sense bit and consequent Unit Check separately.

### X403, initial selection and X603 results, 2026-12-24

The later tests supersede the open items in the X402 baseline above.
These are synthetic instructions. No IBM diagnostic media or CDS is used.
The standalone bench seeded all five fields before resetting without
LOAD. The first run failed on the old register mux (build/x403/red).
The IPL program repeats the checks after the original channel release.

| IN | Seeded | After OUT 58 FF81 | Meaning in this experiment |
|---|---|---|---|
| 53 | 8000 | 0000 | Command Reject clears. Not Initialized was already cleared. CSAR extension stays live. |
| 54 | 0600 | 0000 | Device End plus Unit Check from OUT 53 |
| 5B | A820 | 0000 | Diagnostic outbound tags and Operational In |
| 5C | 1000 | 0000 | No-Op decode |
| 58 | AA88 | 0008 | Bus and parity clear. Interface A and CSAR extension remain visible. |

OUT 58 AA80 is the negative control. The standalone bench also
checks an unselected reset, validity and PCI retention, a blocked
host command in wrap, online No-Op and a separate LOAD with nonzero
diagnostic state. LOAD restores sense 0200. The regular Write, Read
and attention tests follow. Active DMA reset, full sense/status
semantics and the effect of going offline on initialization remain open.

D99-3705E-09 pp. 4.18–19 subtests 1X04–06 and GC30-3004-6 B-30,
B-35 describe initial selection. Use device 0660's low byte with
odd parity (OUT 58 6080). OUT 5B C800 raises Operational, Address
and Select/Hold Out, giving C820 including Operational In. Dropping
Address Out (8800) gives 8830 including Address In. Present No-Op
(OUT 58 0380) then Command Out (A800) to remove Address In, A820.
Dropping all tags releases Operational In in this model. Starting
with 8800 alone never selects. The earlier C800 readback with bus
66 still returns C800. Only settled states at OUT boundaries are
tested. The exact address comparator in wrap, tag delays, invalid
parity response and full command/status service remain unresolved.

GC30-3004-6 B-6 through B-10 and IN 76 define the scanner probes.
At ABAR 0840, OUT 43 8004 sets all twelve check bits (IN 43 FFF0)
and scanner 1 L1 (IN 76 4000). OUT 43 4004 clears both. The request
feeds the CCU priority selector. The IPL test already runs at L1.
The separate priority test asserts adapter L1 and L3 together from
L5 and checks vector 0010. Absent CSB1 returns zero in these probes.
The earlier invalid-address and absent enable checks still require
program check 1000 and explicit clear.

OUT 44 FFA5 then 005A gives IN 44 03A5 then 005A on the first
interface, zero if absent. Only SCF bits 6–7 and PDF are stored.
Other SCF sources, input register staging and other lines are absent.
The next ICW pair is OUT 45 00AB setting LCD A and PCF B, expected
IN 45 AB00 with zero SDF and no intervening line activity. X627
awaits line timing and level 2 service.

All 54 reads including the original 33 pass from LOAD. Fast takes
3242 clocks in both configurations. Delayed takes 11056 absent and
10922 present. See build/x403/final.

### CSB1 register bank and service, 2026-12-24

GC30-3004-6 chapter 7, figure 7-6 and B-9/B-10 govern the new
64-entry bank. LOAD clears it during ROS copy. OUT 44 writes the
program and pad flags and PDF, and bit 0.1 clears the service
interlock. OUT 45 loads LCD/PCF from the low byte. OUT 46 loads
ten SDF bits, of which IN 45 exposes the high eight. L3/L4 OUT 40
and scanner L2 entry snapshot the ICW. Further writes leave that
snapshot intact. L1 retains direct diagnostic readback for the
synthetic tests, a model extension outside the normal input path.

One rotating scan supplies local bit service for Set Mode and idle
lead Disable. Both clear PCF and request L2 with SCF interlock.
L2 IN 40 acknowledges the pending interface. This single outstanding
request model lacks priority arbitration, physical bit clocks, active
modem leads, NRZI and serial transfer. Keep X602 and X627 deferred.
The 65 public reads exercise isolation, invalid and absent selection
and SDF alignment. Fast takes 3577 clocks, delayed 12345 absent and
11982 present. See build/read6/adapters.
