// 3705-II ALD AB006, Volume II, PDF page 14.
// Cable 6, A5 adapter controls
module ab006 #(parameter REMOTE = 0) (
    input wire [0:17] entry,
    output wire [0:17] routed
);
    // Row, pin and CCU signal in drawing order.
    //  0  B06  INTERLOCK
    //  1  D06  SAMPLE
    //  2  B02  ALLOW
    //  3  B04  NOT_INIT
    //  4  D05  GATE
    //  5  D02  ADDR_ERR
    //  6  B13  BAD_DATA
    //  7  D03  SAR_PARITY
    //  8  B08  T0_T1
    //  9  B09  T1_T2
    // 10  B05  RESET_SW
    // 11  B10  GO1
    // 12  B12  GO2
    // 13  D07  POR
    // 14  D09  GO_CS3
    // 15  D10  IPL
    // 16  D11  STORE0
    // 17  D13  STORE1
    assign routed[0:10] = entry[0:10];
    assign routed[11:12] = REMOTE ? entry[11:12] : {entry[12], entry[11]};
    assign routed[13:17] = entry[13:17];
endmodule
