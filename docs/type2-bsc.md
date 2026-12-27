# Type 2 binary synchronous operation

References are one-based PDF pages of GC30-3004-6 ch. 7 and Appendix B,
and drawing numbers in SY27-0107-6 volume II. Compare June 1976 -4
pp. 78–85 and May 1979 -5 pp. 83–90. All three specify silent first
phase, program verification, 355 preload and replacement/repetition.
Do not apply the later chapter's Type 3 scanner SYN logic.

## Bit and register map

IBM numbers left to right. In the 34-bit payload, ICW n maps to [33-n].
See fig. 7-4 p.82, pp.83–85,184–185, MLM B-070/080, B-180/190.

|IBM bits|RTL|Program interface|
|---|---|---|
|0–7 SCF|33:26|IN 44 high byte. OUT 44 high byte ones clear 0,1,2,3,5. 4 read only. 6,7 replaced.|
|8–15 PDF|25:18|IN/OUT 44 low byte. One character, no FIFO.|
|16–19 LCD|17:14|IN 45 [15:12], OUT 45 [7:4]. C EBCDIC SYN 32, D USASCII SYN 16. 8/9 SDLC monitor/data.|
|20–23 PCF|13:10|IN 45 [11:8], OUT 45 [3:0].|
|24–33 SDF|9:0|OUT 46 [9:0]. IN 45 low byte shows [9:2]. Remaining bits via 47 outside this phase.|
|41 pending|extra RAM bit|Unserved request behind occupied priority slot. No program write.|

SCF masks 80 stop/break (SDLC abort), 40 service interlock, 20
overrun/underrun, 10 modem check, 08 received line signal detector
(RLSD or DCD), 04 SDLC flag or remembered zero insertion inhibit,
02 program flag, 01 start-stop pad or SDLC inhibit. 80,04,01 have
no BSC protocol function. Error inhibits 40. Clearing service never
clears a latched error. Program changes PDF on every OUT 44.

## State transitions

All rows describe hardware after program selection. IRQ means request L2
via interrupt go, subject to pending and priority. MLM B-080 and B-310
(pp.111,137) show branches and gates. Tag denotes the marker bit, never
a data bit. B-410 and B-420 (pp.148–149) show the actual wires.

|PCF|Condition|Action and ICW changes|Next|IRQ|PoO page|
|---|---|---|---|---|---|
|0|scan|hold|0|no|85|
|1|mode service|load mode from SDF including DTR [5]|0|yes|85–86,89|
|2|DSR active regardless of DCD|monitor phase|4|yes|86|
|3|DSR or ring|wait for program Set Mode|0|yes|86|
|4 or 5|RX bit|shift into SDF 0, compare most recent eight real bits|same on mismatch|no|86|
|4 or 5|first SYN|replace SDF with 080, preserve PDF|7|no|86|
|7|RX tag reaches SDF 9|new bit plus previous seven to PDF, SDF 080|7|yes|81,86|
|8|CTS low|assert RTS, hold mark and preload|8|no|86–87|
|8|CTS high|enable serial output|9|no|87|
|9 or A|non-tag|send SDF 9 and shift toward 9, zero fill|same|no|87|
|9 or A|SDF = 001|send PDF 7, load 080 OR (PDF >> 1)|same|yes|87|
|C|draining|finish SDF then release RTS and transmit mode, wait for CTS low|C|no|88|
|C|drained, CTS off|clear SDF and resume hunt|5|yes|88|
|D|drained|same with RTS retained, no CTS wait|5|yes|88|
|F|disable|drop DTR and reset line controls, wait for both DSR and DCD low|F then 0|only at completion|88|
|7,9,A|transfer with 40 set|overlay PDF on RX or reuse PDF on TX, set 20 clear 40|same|yes|81|
|5,7,8,9,A,D|DSR low|set 10 clear 40|unchanged|no separate IRQ|81|
|9,A,D|CTS low|same check|unchanged|no separate IRQ|81|

PCF 6 belongs to SDLC, B to start-stop, E unused. A drives New Sync
on suitably equipped four-wire masters. Software changes A to 9 on loading
the last PDF, then selects C/D at the next service. PCF 4 omits the DSR
check. BSC carrier loss alone is neither a modem check nor a PCF change.
Use a fresh hunt to discard phase. The p.81 explicit list takes precedence
over MLM p.108 shorthand “5 through D” for C. B-310 has no independent
modem error input to interrupt go.

## Sequencing and boundaries

LIB bit enables are synchronous to clk. Serial order is low bit first,
including USASCII's eighth bit. The p.85 X1 labels appear inconsistent
with the actual 32 example on B-420 and PDF 7 first on B-410. These
drawings and the wire tests settle the choice. RX shifts right, and
{incoming,SDF[9:3]} forms the octet. The first subsequent octet goes
to the program even if it is not SYN. Software returns to 5 on mismatch.
Hardware neither analyzes blocks nor inserts check bytes.

Program initializes 0, OUT 46, OUT 44, then 8. B-410 shows 1AA,
eight data bits AA and a tag. All three PoO editions specify 355,
which shifts nine alternating bits starting and ending in one. Treat
the highest set bit as tag in either case. NCP uses 003, one mark
before PDF. Modem clock example uses PDF SYN then SYN. Business clock
example uses PDF AA, another AA and two SYNs. These are program choices.
Mode SDF [6] wrap, [5] DTR, [4] synchronous, [3] external clock,
[2] rate, [1:0] oscillator. Actual oscillators, ring, wrap and physical
clock recovery are outside the current pin model.

At L2 entry the attachment base selects ABAR and freezes the input
register. First L2 IN 40 releases that slot. Another IN 40 in the
same handler cannot release its successor. IN 44/45 read the snapshot,
even after OUT 44/45/46. L3/4 OUT 40 captures a fresh snapshot. L1
direct diagnostic reads are a retained model extension. See pp.81,84,
90–91, MLM II B-200, B-290, B-310/320 and volume III p.113.

## FPGA scheduling

The 64-slot cursor uses one distributed RAM write port. LOAD clears one
word per cycle during ROS copy. A synchronous 023 enable reserves the
scan port immediately, so the bit and ICW are updated on the same edge.
An overlapping OUT uses the next free cycle to merge into the resulting
word. ABAR remains stable until then under the CCU instruction spacing
rule. With the present inputs the system requires isolated bit strobes
with a free system cycle between them. The 020 serializer and receiver
buffer their work until the rotating scan reaches them. Allow a full
rotation plus program and bit slots between 020 bit enables. Both 2604
and 5208 clocks/bit exceed this by a wide margin. Do not feed raw
asynchronous modem signals to these ports.

A rotating visit also serves as the background business clock request
for modem control, including ending Set Mode. This abstracts LIB timing.
line23_clock_mode[4:0] exports the five
clock selection latches. line23_new_sync follows A. The external source
supplies the selected enables. TX holds mark while CTS is absent and
retains SDF for restart. BSC receives samples supplied by the interface
with DTR active, including samples without carrier. DCD affects SCF4.
No bits are synthesized during a receive clock outage.

The slot and bit 41 separate request presentation from data progress.
Every visit can update a word even with the priority slot occupied or L2
running. A pending bit coalesces events. The next eligible visit after
release can acquire the slot. There is one shared priority class in this
implementation. Physical port assignment remains fixed. For SDLC only,
the existing serializer takes over after the unstuffed SDF prefix.
Complete SDLC tag/stuff timing and ICW readback remain Session 2 work.

## Modem and transparent traffic checks, 2026-12-27

GC30-3004-6 PDF pp. 81, 86–88 distinguishes waiting for CTS in 8
from losing CTS in 9. The offline peer withholds the first grant for
15,624 clocks. The port test removes CTS two bits into the 1AA
prefix in 9. IN 44 reads 1832, with modem check set and interlock
clear. Three more bit enables give mark with RTS high, no valid
data and no service. Restore CTS, clear check with OUT 44 1032 and
verify the six remaining prefix bits, 32 and service 4832. This
tests the model's pause and resume policy. It does not establish
physical clock behavior when a modem loses CTS.

[IBM GA23-0060-0, p. 5-3](https://www.bitsavers.org/pdf/ibm/3270/GA23-0060-0_3271_3272_3275_Description_and_Programmers_Guide_Nov80.pdf#page=81)
describes an unselected EBCDIC 3271 observing traffic for another
station. In control mode DLE STX starts monitoring. The monitor
ignores apparent EOT, addresses and ordinary text, including an
escaped DLE. DLE SYN renews a three-second interval. DLE followed
by ITB, ETX, ETB or ENQ ends monitoring. The Python test models
that interval with supplied millisecond timestamps. A bare SYN
does not renew it. The separate serial test observes every octet
after initial synchronization at IN 44, including doubled DLE and
DLE SYN. Neither test represents a selected 3271 accepting binary
display data. No transparent BCC, ITB chaining or line timeout
hardware is implemented by these tests.
