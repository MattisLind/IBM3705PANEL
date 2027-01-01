# Instruction coverage through the host poll

The table gives hexadecimal value/mask pairs, retirements in the 479-step baseline, one-based SY27-0107-6 volume 1 PDF pages and pinned i3705_cpu.c case lines. Each row matched R5 on the executed path. Coverage excludes unobserved encodings and operand combinations. NZ means C set for nonzero and Z set for zero. A dash means flags preserved.

| Instruction | Value/mask | Count | Operation | C,Z | IBM | R5 |
|---|---|---:|---|---|---:|---:|
| ST | 0082/8883 | 10 | Store low 18 bits, preserve upper 14 | – | 111 | 1575 |
| OUT | 0004/880F | 41 | Register alias or external output | – | 157 | 2092 |
| B | A800/F800 | 32 | Relative branch | – | 147 | 753 |
| LRI | 8000/F800 | 20 | Replace selected byte | NZ byte | 100 | 853 |
| BCL | 9800/F800 | 64 | Branch if C | – | 147 | 767 |
| ORI | D000/F800 | 37 | Inclusive OR into selected byte | NZ byte | 100 | 1000 |
| ARI | 9000/F800 | 61 | Add shifted or unshifted immediate | overflow, zero of selected width | 100 | 877 |
| TRM | F000/F800 | 23 | Test selected byte AND immediate | NZ intersection | 100 | 1060 |
| BZL | 8800/F800 | 18 | Branch if Z | – | 147 | 783 |
| XR | 00C8/88FF | 18 | XOR all 18 bits | NZ except R0 | 104 | 1877 |
| LH | 0001/8881 | 6 | Load halfword, clear X | NZ except R0 | 111 | 1485 |
| IN | 000C/880F | 16 | Read register alias or external port | – | 155 | 1984 |
| STH | 0081/8881 | 62 | Store low 16 bits | – | 111 | 1517 |
| BB | C800/C800 | 71 | Branch on selected bit, MSB first | – | 147 | 829 |

Relative offsets use sign and even magnitude from the incremented IAR. Immediate operations and BB select odd registers. Base zero substitutes X'700' for halfword operations and X'780' for ST. R0 as store source writes zero. OUT from R0 to the register file regenerates parity in the original machine and leaves data unchanged here. Other cross-group aliases trap. All instructions outside the table trap, including BCT, LA, BAL, EXIT, byte storage operations and the remaining arithmetic, logic, shift and compare families.

## Open hardware questions

* At X'52', ARI 90FF changes R1 from 0FFFE to 1FEFE in R5. The RTL matches. Page 100 explicitly includes byte X for N=1 and describes byte 0 for N=0. Carry into X for N=0 needs confirmation against the detailed logic or diagnostics before hardware sign-off.
* R5 notes an unimplemented special case for ST at X'10'. Both models start with cleared registers. A warm hardware LOAD with saved pre-LOAD state is outside the evidence here.
* Volume 1 p. 190 describes interrupt and adapter behavior. The reference checks one deterministic timing of that interaction. It does not settle concurrent device ordering or prove all level priorities.

## Through N16A Write IPL status

The additional executed subset follows pinned i3705_cpu.c lines 971 (XRI),
1461 (STC), 1695 (XHR), 1809–1874 (AR, SR and CR) and 2404–2440 (BAL
and LA). BAL and LA fetch their second halfword in I2 per volume 1 p. 66.
BA00 at 00404 links 00408 in R2 and loads 00412 into R0. STC uses I2
to read, merge one byte and write the full word. AR and SR operate on 18 bits, CR compares
unsigned registers, and XHR preserves X. These tests cover the executed
operands only. The captured trace omits C/Z and even registers, so the
harness checks the BAL link separately and exercises the compare via the
loader's storage clear loop.

## Through Write Break status

* L (0002/8883, R5 line 1544, volume 1 pp. 111, 123–126) reads
  extension bits in I2 and the low halfword in I3. The first new
  instruction at 00498, 2506, loads R5 with 1FE88.
* LR (0088/88FF, R5 line 1787) copies all 18 bits. After ARI adds
  four, 5088 at 0049C transfers control to 1FE8C. Both loads set
  C for nonzero and Z for zero except when targeting R0.
* NRI (E000/F800, R5 line 1029) ANDs the selected byte with the
  immediate, preserves the other bits and sets C/Z from that byte.
  E708 at 1FE96 was the next decode fault after adding L and LR.

The integrated bench checks both loads at retirement. Execution through
status exercises NRI without a separate R5 flags comparison.

## First ordinary Write

The first unsupported operation was CA2 command 01. No additional
CCU opcode was needed. The bench checks this level 1 I/O sequence
in both replay speeds and live operation. Poll repetitions depend
on arrival time. IN and OUT use I1 (volume 1 pp. 155 and 157).

| PC | Opcode | Operation | Value |
|---|---|---|---|
| 1FEC0 | 717C | IN 77 | 0008 |
| 1FECC | 515C | IN 55 | 0100 |
| 1FED6 | 512C | IN 52 | 0000 |
| 1FF70 | 5104 | OUT 50 | 0400 |
| 1FF76 | 5154 | OUT 55 | 2000 |
| 1FF7C | 5744 | OUT 54 | 0400 |
| 1FF82 | 5174 | OUT 57 | 003E |

These PCs come from executing the transferred loader in RTL.
The R5 adapter snapshots corroborate the resulting register state.

## Second ordinary Write

The second service follows the same seven level 1 I/O events in
the table above, including IN 52 with zero residual. Between IN 52
and OUT 50, RTL executes these stores in order (SY27-0107-6 volume
1, pp. 66–67, 111, 127–130, 155 and 157 for cycles and operations).

| PC | Opcode | Acknowledged storage writes |
|---|---|---|
| 1FF5A | 2381 | STH 90A0 at 0400 |
| 1FF60 | 2385 | STH 8760 at 0404 |
| 1FF64 | 2186 | ST 0428 at 0406, then byte 60 at 0405 |
| 1FF52 | 2182 | ST FFD8 at 0402, then byte A1 at 0401 |

The final ST supplies the high address bit for 1FFD8. The service
order is checked against the RTL trace. R5 supplies the resulting
CW values but lacks a retirement trace for this part of the loader.

## Third ordinary Write

Level 1 repeats the seven I/O events in the first Write table.
After IN 52 and before OUT 50, the RTL trace shows STH at 1FF50
(opcode 2381) writing 8800 at 0400. ST at 1FF52 (2182) writes
0600 at 0402 and updates the extension byte at 0401 to 00.
The bench checks all five enabled byte writes in order. The
resulting CW is 8800 0600. No new CCU instruction was needed.

The first development mismatch was in CA2 during the second CW
fetch (PC 1FEC8, opcode 98BC in fast replay). Deriving IN 5C from the current state dropped mask 0020
between segments. Latching inbound processing through reply fixed
it. This was an adapter signal mismatch with no failing CCU opcode.

## N16A relocation, initialization and level 3 service

Additional encodings exercised by the complete load are listed below.
See SY27-0107-6 volume 1 pp. 66, 100, 103–105, 131, 147, 155–160 and
the corresponding opcode cases in the pinned i3705_cpu.c.

| Operations | Hex value(s) / mask | Behavior checked |
|---|---|---|
| SRI, CRI | A000, B000 / F800 | Subtract selected immediate with borrow, compare selected byte |
| LCR, ACR, SCR, XCR, OCR, LCOR | 0008, 0018, 0028, 0048, 0058, 0078 / 88FF | Odd-register byte selection, parity, arithmetic, logical results and shifted-out bit |
| LHR, AHR, SHR, CHR | 0080, 0090, 00A0, 00B0 / 88FF | Halfword load preserving destination X, add, subtract and unsigned comparison |
| LOR | 00F8 / 88FF | Logical right shift across all 18 bits, carry from bit shifted out |
| IC | 0800 / 8880 | Read addressed byte, set C on even parity and Z on zero |
| ICT, STCT | 0010, 0030 / 88FF | Use old base address, increment base once, transfer one lane in I2 and preserve C/Z |
| BCT | B880 / F880 | Decrement high byte or halfword and branch on nonzero, preserve C/Z |
| BALR | 0040 / 88FF | Read sequential word in I2 and link and branch through registers, with zero field suppression |
| EXIT | B840 / FFFF | End current level, wait for eligible level 3 |

At 1FEE4, L (220A) reads the final record at 00408 into R2 as
13728. ICT/STCT/BCT at 1FEEE–1FEF2 transfer 40 bytes from 1FFD8
to 00400. The STH loop at 1FEFA clears 13A80–1FE89. LR at 1FF0E
(2088) transfers R2 to R0. At 13728, A820 branches to 1374A.
NCP saves registers, initializes storage and issues control outputs.
EXIT at 08930 leads to 00100 (73FC) in level 3. OUT 54 at 074CE
and OUT 57 at 074D4 supply the final status and release.

The headless R5 comparison initially diverged at 089CA, opcode
33F8, Write 158, flags 0901, pointer 0040C, residual and control zero.
R5 retained Z=1 despite shifting 08930 to 04498. The LOR case
tests stale Rfld after decoding R1fld. Volume 1 p. 105 preserves
flags for destination R0 only. The generated load comparison CPU
tests R1fld instead. The pinned checkout and captured logs remain
unchanged. The synthetic LOR vectors include both nonzero and zero
results. This coverage applies to the operand combinations tested.

## CXFPRIOR branch coverage

The existing CCU implements the required operations. IN 77DC samples
7D into R7. TRM F610 masks the high byte with 10 without modifying
R7. The synthetic vectors distinguish 0800 (Z set) from 1000 (C set).
BZL 884A adds 4A to the advanced PC when Z is set. In CXFINIT the
destinations are 138AE and 13864. The caller tests the low byte with
LCR 7708 and branches with 8804. The error path executes LRI 8740
and AHR 7290. See [the full check](verification.md#n16a-startup-validation).

## INITEST validity branches

See build/initest/disassembly/README.md. To regenerate path.txt run
`python3 build/initest/disassembly/decode.py` from the project root.
The decoder uses the pinned
R5 opcode table. Its path.txt lists 119 baseline RTL instructions from
00404 through 004F2 and selected untaken alternatives. The original live R5 log covers 75 instructions.
[Two offline R5 runs](verification.md#isolated-r5-readback) independently
confirm every executed edge below. All are level 1 group 0. The detour
0042E → 00670 returns via a direct branch at 0067C to 00430.
The branches at 00604 and 00596 also have explicit destinations.

| PC | Observed operation and consequence |
|---|---|
| 005D8, 005DE | STH reuses previously executed locations 0043A and 00438 for a control word. |
| 005EC–005F4 | OUT 50 selects 00438, OUT 51 selects 00450, OUT 55 writes 3050. |
| 005F6–005FA | The skip branch falls through. IN 55 reads 0121. BB D804 tests R1H mask 20 (INCWAR valid). Clear takes execution to 005FC. |
| 005FC–00604 | Load 14 into R1L, giving 0114. Branch via 00604 to 0058A. |
| 0058A–00596 | Set R7H to 05 and R5H mask 20. Save R1 at 00764 and return to 00606. |
| 0061A–00620 | OUT 54 writes 053E, OUT 57 releases with 003E. The channel returns 0D including unit exception. R5H mask 20 selects 0064E. |
| 0064E–00650 | Reload the saved word and branch to 004DE. |
| 004DE–004F2 | Store at 00418. R5H masks 20 and 80 select 004E4 and 004EC. OUT 79 writes 2000, then OUT 70 hard-stops R5. |

In the revised RTL, R1H = 31 has both 20 and 10 set. Each BB
adds four to the already advanced PC. D804 at 005FA reaches 00600,
where D884 reaches 00606, bypassing codes 14 and 15. R7 advances
from 042E to 043E without the error handler setting its high byte
to 05. Clearing mask 10 in R5H leaves 80EF. Device end 04 therefore
returns 0C with channel end. The error bit 20 is clear at 00620.
Execution continues via 00622, 00624, 00634 and 0063E to 0064C,
0046A and 0046E. After the store at 004DE the clear bit permits
004E2 to skip OUT 70. At 004F6 the branch reaches 00510.
IN 77 returns zero, so the request tests fall through to A81D
at 0052A (0052C minus 001C). See [bounded replay](verification.md#initest-comparison).
