// 3705-II ALD AB004, Volume II, PDF page 12.
// Cable 4, A4 channel controls and ADBUS X
module ab004 #(parameter REMOTE = 0, TYPE1 = 0) (
    input wire [0:17] entry,
    output wire [0:17] routed
);
    // Row, pin and CCU signal in drawing order.
    //  0  B02  ENA1
    //  1  B04  ENA2
    //  2  B05  DISA1
    //  3  B06  DISA2
    //  4  B08  ENB1
    //  5  B09  ENB2
    //  6  B10  DISB1
    //  7  B12  DISB2
    //  8  D06  BID1
    //  9  D07  BID2
    // 10  B13  ENABLED_A1
    // 11  D02  ENABLED_A2
    // 12  D03  ENABLED_B1
    // 13  D05  ENABLED_B2
    // 14  D09  BID_CS3
    // 15  D10  XP
    // 16  D11  X6
    // 17  D13  X7
    // C3 to C5. Remote boards do not cross the pairs.
    wire [0:13] paired;
    genvar i;
    for (i = 0; i < 14; i = i + 2) begin : pairs
        assign paired[i:i+1] = REMOTE ? entry[i:i+1] : {entry[i+1], entry[i]};
    end
    // Note 2. Type 1 CA stops the interface signals and BID1.
    assign routed[0:13] = TYPE1 ? {9'bz, entry[9], 4'bz} : paired;
    assign routed[14:17] = entry[14:17];
endmodule
