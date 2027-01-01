// 3705-II ALD AB002, Volume II, PDF page 10.
// Cable 2, U4 outbus
module ab002 (
    input wire [0:17] entry,
    output wire [0:17] routed
);
    // Row, pin and CCU signal in drawing order.
    //  0  B02  OUTBUS0_P
    //  1  B04  OUTBUS0_0
    //  2  B05  OUTBUS0_1
    //  3  B06  OUTBUS0_2
    //  4  B08  OUTBUS0_3
    //  5  B09  OUTBUS0_4
    //  6  B10  OUTBUS0_5
    //  7  B12  OUTBUS0_6
    //  8  B13  OUTBUS0_7
    //  9  D02  OUTBUS1_P
    // 10  D03  OUTBUS1_0
    // 11  D05  OUTBUS1_1
    // 12  D06  OUTBUS1_2
    // 13  D07  OUTBUS1_3
    // 14  D09  OUTBUS1_4
    // 15  D10  OUTBUS1_5
    // 16  D11  OUTBUS1_6
    // 17  D13  OUTBUS1_7
    assign routed = entry;
endmodule
