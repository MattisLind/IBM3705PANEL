// 3705-II ALD AB003, Volume II, PDF page 11.
// Cable 3, V5 register address and bids
module ab003 (
    input wire local_decode,
    input wire [0:17] entry,
    output wire [0:17] routed
);
    // Row, pin and CCU signal in drawing order.
    //  0  B02  REG0
    //  1  B04  REG1
    //  2  B05  REG2
    //  3  B06  REG3
    //  4  B08  REG4
    //  5  B09  REG5
    //  6  B10  REG6
    //  7  B12  REG7
    //  8  B13  REGP
    //  9  D02  SAMPLE_OUT
    // 10  D03  GATE_IN
    // 11  D05  GATE76
    // 12  D06  GATE77
    // 13  D07  RESET
    // 14  D10  BID1
    // 15  D11  BID2
    // 16  D13  BID3
    // 17  D09  DECODED
    assign routed[0:16] = entry[0:16];
    // D09 OE continuity, including the note 3 dummy-board jumper.
    assign routed[17] = entry[17] | local_decode;
endmodule
