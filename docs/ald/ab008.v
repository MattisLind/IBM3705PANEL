// 3705-II ALD AB008, Volume II, PDF page 16.
// Cable 8, A3 identification, requests and common bits
module ab008 (
    input wire [0:1] available,
    input wire [0:2] local_bits,
    input wire [0:17] entry,
    output wire [0:17] routed
);
    // Row, pin and CCU signal in drawing order.
    //  0  B02  ID1
    //  1  B04  ID2
    //  2  B05  ID3
    //  3  B06  ID4
    //  4  D11  AVAILABLE3
    //  5  D13  AVAILABLE_P
    //  6  B08  WANT1
    //  7  B09  WANT2
    //  8  B10  WANT3
    //  9  B12  WANT4
    // 10  B13  COMMON_A1
    // 11  D02  COMMON_A2
    // 12  D03  COMMON_A3
    // 13  D05  COMMON_A4
    // 14  D06  COMMON_B1
    // 15  D07  COMMON_B2
    // 16  D09  COMMON_B3
    // 17  D10  COMMON_B4
    // ID and availability travel A3 to A5. The three return
    // groups travel A5 to A3, inserting this CS in the first slot.
    assign routed[0:3] = {entry[1:3], entry[0]};
    assign routed[4:5] = entry[4:5] & available;
    assign routed[6:9] = {local_bits[0], entry[6:8]};
    assign routed[10:13] = {local_bits[1], entry[10:12]};
    assign routed[14:17] = {local_bits[2], entry[14:16]};
endmodule
