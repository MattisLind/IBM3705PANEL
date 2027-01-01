// 3705-II ALD AB005, Volume II, PDF page 13.
// Cable 5, U5 adapter data
module ab005 (
    input wire [0:17] entry,
    output wire [0:17] routed
);
    // Row, pin and CCU signal in drawing order.
    //  0  B02  ADBUS0_P
    //  1  B04  ADBUS0_0
    //  2  B05  ADBUS0_1
    //  3  B06  ADBUS0_2
    //  4  B08  ADBUS0_3
    //  5  B09  ADBUS0_4
    //  6  B10  ADBUS0_5
    //  7  B12  ADBUS0_6
    //  8  B13  ADBUS0_7
    //  9  D02  ADBUS1_P
    // 10  D03  ADBUS1_0
    // 11  D05  ADBUS1_1
    // 12  D06  ADBUS1_2
    // 13  D07  ADBUS1_3
    // 14  D09  ADBUS1_4
    // 15  D10  ADBUS1_5
    // 16  D11  ADBUS1_6
    // 17  D13  ADBUS1_7
    assign routed = entry;
endmodule
