# Phase 5 memory interface

Use the positive logic ports of [ald_execute](execute.v) with FET frame 1
selected. The [transaction fixture](execute_tb.v) supplies read data and
observes writes using these ports. It has no persistent memory. The timing
below describes settled phases in this simulation. The
[maintenance manual, charts 7-230 and 7-250](../../requirements/SY27-0107-6_3705_MLM_Vol_1_May1979.pdf#page=221)
and [CC timing notes](README.md#storage-call-and-m-bus-timing) give the
underlying FET sequence and modeling assumptions.

## Persistent memory implementation

[ald_machine](../../sim/ald_machine.v) joins this interface to
[ald_ram](../../rtl/ald_ram.v). The latter is a synchronous single-port
array of `WORDS` entries (default 65536, maximum 131072). Each entry
contains `{high_byte_parity,low_byte_parity,data[15:0]}`. The simulation
adapter samples the T0 indicator `SAMPLE_NS` after each oscillator edge,
default 3 ns. Its rising edge clocks the array. Only a qualified frame
call causes a read or write. Change the offset within the 62.5 ns phase
to explore settle time. There is no variable latency handshake.

The simulator leaves uninitialized words unknown. Preload `ram.words`
with packed words before the first A phase. The [diagnostic](../../sim/ald_machine_tb.v)
uses `put` to supply odd parity at a byte address. Reset clears the
response and sticky `address_error` and preserves all words. Frame reset
inhibits the sampled call without changing response or data. The RAM
checks all 17 address bits before indexing. A missing word raises
`address_error`, drops the write or returns unknown data on read. This
is a simulation status output, independent of the IBM machine checks.

## Signals at the frame

Directions are relative to the CCU. All names in this table are active
high or positive binary. The complete pin mapping is in
[storage-connections.csv](storage-connections.csv). See
[frame_sheets.v](frame_sheets.v) for the cable wrappers.

| Port | Direction | Source or destination | Meaning |
|---|---|---|---|
| `frame_address[17:1]` | out | DS001 through AM001 | 17-bit word index, valid during each call |
| `frame_call` | out | CM001 w304 → CM003 w136 → DS001 w305 → AM001 w163 | One read or write transaction per pulse |
| `frame_store_new` | out | CM001 w310 → DB101 w202 → AM001 w169 | 0 read, 1 write during a call |
| `frame_mem_reset` | out | CM001 w203 → DB101 w201 → AM001 w167 | Reset the frame cycle logic. Retain the memory contents. |
| `sense[15:0]` | in | AM002 w40–54 and w58–72, even pins | Complete word from the selected read address |
| `read_parity[1:0]` | in | AM002 w38 and w56 | Stored odd parity, bit 1 high byte and bit 0 low byte |
| `write_data[15:0]` | out | SDR and DP993/DR993 through DS002–005 and AM002 | Complete replacement word during a write call |
| `write_parity[1:0]` | out | AM002 w179 and w186 | Odd parity, bit 1 for the high byte, bit 0 for the low byte |

CC007 w542 (`storage_call_n`) is an active-low upstream probe. CM001
qualifies it with reset and CM003 selects the frame. Use `frame_call` at
the adapter. The clock, `abcd` and `phase` can synchronize the simulator.
The adapter needs no instruction, OP, register or I-cycle information.
There is no ready, acknowledge, wait or byte-enable input to this interface.

## Timing contract

The fixture uses 8 MHz with both transitions. Each T phase lasts 62.5 ns.
The four ABCD intervals each last 250 ns. A cycle lasts 1 µs. Both
`abcd[3:0]` and `phase[3:0]` progress through 8, 4, 2, 1 in hex.
The table gives the normal settled outputs during the 26 transaction
cycles in `build/ald/store.csv`. Times are relative to A.T0.

| Interval | ns | Call | Store new | Memory reset | Adapter action |
|---|---|---|---|---|---|
| A.T0–T3 | 0–250 | 1 | 0 | 0 | Read once, latch address and response |
| B.T0–T1 | 250–375 | 0 | 0 | 0 | Hold response |
| B.T2–T3 | 375–500 | 0 | 1 for store | 0 | Hold response |
| C.T0–T3 | 500–750 | 1 for store | 1 for store | 0 | Commit one word on a qualified write |
| D.T0–T1 | 750–875 | 0 | 0 | 1 | End the frame cycle |
| D.T2–T3 | 875–1000 | 0 | 0 | 0 | Prepare for the next A |

A runnable adapter can sample once per T0 after the CCU has settled.
The fixture samples **3 ns after each oscillator transition** and presents
`sense` at that A.T0 sample. This offset avoids delta-cycle races. It
does not measure hardware setup or hold time. Hold the returned word until
the next read, even across a write to the same address. This covers I1.B
OP capture and the operand parity window through C.T1. A live combinational
read that follows changing SAR or newly written data can corrupt that
window. The fixture checks write address, data and parity throughout C.
Choose one settled sample such as C.T0 for the write. Never write on
`frame_store_new` alone or once per T phase.

The fixture pulses `test_reset` for 25 ns with `reset` asserted, holds reset
for two complete revolutions, then releases it before D.T2 so that CM001
can pass the first A call. CC001 still needs its simulation seed. Inhibit
transactions during initial reset. Idle cycles can produce A reads while
the clock runs. A read does not imply instruction execution.

## Addressing, data and parity

Use `frame_address` directly as the array index. The aligned byte address
is `{frame_address, 1'b0}`. SAR bit 0 stays inside the CCU. The even byte
is IBM byte 0 (`[15:8]`), the odd byte IBM byte 1 (`[7:0]`). IBM bit 0
is the MSB of each byte. The full interface spans 131072 words (256 KiB).
Frame 1 is selected by fixed CM003 inputs. Installed capacity is an adapter
choice. A 128 KiB instance needs 65536 words and should report addresses
outside that range instead of silently truncating bit 17. The address
bench exercises the full bus including wrap at byte address `3FFFE`.

Every store begins with a read. The ALDs merge partial writes into the
old word. The adapter only stores complete words. Examples from the
immutable response fixture with R1 = `1ABCD` follow. Values are hex.

| Operation | SAR byte address | Word index | Old word | Write |
|---|---|---|---|---|
| Store upper character, even | 102 | 81 | 5AA5 | ABA5 |
| Store upper character, odd | 103 | 81 | 5AA5 | 5AAB |
| Store halfword | 102 | 81 | 5AA5 | ABCD |
| Store fullword, I2 | 106 | 83 | 6B39 | ABCD |
| Store fullword, I3 | 104 | 82 | 9BD2 | 9BD1 |

The fullword occupies two words. The lower-addressed word retains its
upper 14 bits and receives the two extension bits at positions 1 and 0.
A fullword load reads the extension word first. The fixture does not
retain earlier stores, so later expected values in this trace must be
adjusted when using writable RAM.

AM002 data pins are negative. The wrapper converts both directions.
Parity is positive and the expected value is
`{~^write_data[15:8], ~^write_data[7:0]}`, except during deliberate
diagnostic injection. The RAM returns stored parity on `read_parity` for
the entire response window. The immutable transaction fixture and
hybrid backplane still calculate read parity from the supplied data. The current
[parity trials](parity_tb.v) inject faults internally.

**Drawing discrepancy.** DS005 w114 prints negative STORE BIT 1.P.
Its input w87 and destination AM002 w20 print positive. DS005 connects
them directly. The current model retains positive store parity and passes
the connector and diagnostic tests. This route remains provisional.
See [Volume III p93](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_DB_DZ_Vol3.pdf#page=93)
and [Volume II p23](https://bitsavers.trailing-edge.com/pdf/ibm/3704_3705/3705-II_ALD_AA_CV_Vol2.pdf#page=23).

## Reproduce the audit

Run `make check-ald-phase45` for both inventories and the focused timing,
selector, execution, address, storage and parity regressions. Run
`make check-ald` for all benches and the hybrid IPL tests. For waveform
inspection run `make wave-ald-store` to produce `build/ald/execute.vcd`
and `build/ald/store.csv`. The latter contains 416 settled samples,
26 read pulses and seven write pulses. Its `word_address` is the frame
index. `SAR` includes the byte bit. The first 13 instructions in the VCD
precede the address-selected portion exported to CSV.

Physical gate timing, storage protection, multiple-frame
selection and arbitration with an active adapter remain outside this
contract. The tests establish phase behavior for the selected configuration.
