// 3705-II ALD AB007, Volume II, PDF page 15.
// Cable 7, A2 line address and priority
module ab007 (
    input wire [0:2] available,
    input wire [0:17] entry,
    output wire [0:17] routed
);
    // Row, pin and CCU signal in drawing order.
    //  0  B02  LINE0
    //  1  B04  LINE1
    //  2  B05  LINE2
    //  3  B06  LINE3
    //  4  B08  LINE4
    //  5  B09  LINE5
    //  6  B10  LINE6
    //  7  B12  LINE7
    //  8  B13  LINE8
    //  9  D02  LINE9
    // 10  D03  LINEP
    // 11  D05  SYNC
    // 12  D06  FETCH
    // 13  D07  T2_T3
    // 14  D09  T3_T0
    // 15  D10  AVAILABLE0
    // 16  D11  AVAILABLE1
    // 17  D13  AVAILABLE2
    // One CS stage from A2 toward A4. I on B04, A on D10/D11/D13.
    assign routed[0:1] = {entry[1], ~entry[0]};
    assign routed[2:14] = entry[2:14];
    assign routed[15:17] = entry[15:17] & available;
endmodule
