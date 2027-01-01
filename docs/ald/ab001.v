// 3705-II ALD AB001, Volume II, PDF page 9.
// Cable 1, V4 inbus
module ab001 (
    input wire [0:17] entry,
    output wire [0:17] routed
);
    // Row, pin and CCU signal in drawing order.
    //  0  B02  INBUS0_P
    //  1  B04  INBUS0_0
    //  2  B05  INBUS0_1
    //  3  B06  INBUS0_2
    //  4  B08  INBUS0_3
    //  5  B09  INBUS0_4
    //  6  B10  INBUS0_5
    //  7  B12  INBUS0_6
    //  8  B13  INBUS0_7
    //  9  D02  INBUS1_P
    // 10  D03  INBUS1_0
    // 11  D05  INBUS1_1
    // 12  D06  INBUS1_2
    // 13  D07  INBUS1_3
    // 14  D09  INBUS1_4
    // 15  D10  INBUS1_5
    // 16  D11  INBUS1_6
    // 17  D13  INBUS1_7
    assign routed = entry;
endmodule
