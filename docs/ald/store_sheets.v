// Volume III pp. 72–73, 79, 81–82 and 87. The high four bits of
// each byte are the positive DN001/002 and DQ001/002 SDR exits.
// CK001 drives parity injection. DP993 FLOAT is held low.
// The spare X positions w54/66/70 are unused on byte 0. Tie to the
// zero-data, odd-parity state at AC instead of asserting unused checks.
module ald_store (
    input wire force_store_error,
    input wire [17:0] sdr,
    input wire [2:0] sdr_p,
    input wire gate_x, inhibit0, inhibit1,
    output wire [15:0] store_data,
    output wire [1:0] store_p_n, sdr_error_n
);
    assign store_data[15:12] = sdr[15:12];
    assign store_data[7:4] = sdr[7:4];
    dp993 sheet_dp993 (
        .w2(1'b1), .w6(force_store_error), .w10(inhibit0), .w14(~sdr[15]), .w18(~sdr[14]),
        .w22(~sdr[13]), .w26(~sdr[12]), .w30(~sdr[11]), .w34(1'b1), .w38(1'b1),
        .w42(1'b1), .w46(~sdr[10]), .w50(~sdr[9]), .w54(1'b0), .w58(~sdr[8]),
        .w62(sdr_p[1]), .w66(1'b0), .w70(1'b0), .w74(1'b0),
        .w203(store_data[11]), .w216(store_data[10]), .w229(store_data[9]),
        .w242(store_data[8]), .w303(store_p_n[1]), .w332(sdr_error_n[1]));
    dr993 sheet_dr993 (
        .w2(1'b1), .w6(force_store_error), .w10(gate_x), .w14(inhibit1), .w18(~sdr[7]),
        .w22(~sdr[6]), .w26(~sdr[5]), .w30(~sdr[4]), .w34(~sdr[3]), .w38(1'b1),
        .w42(1'b1), .w46(1'b1), .w50(~sdr[2]), .w54(~sdr[1]), .w58(~sdr[17]),
        .w62(~sdr[0]), .w66(sdr_p[0]), .w70(~sdr[16]), .w74(~sdr_p[2]),
        .w218(store_data[3]), .w231(store_data[2]), .w244(store_data[1]),
        .w257(store_data[0]), .w311(store_p_n[0]), .w304(sdr_error_n[0]));
endmodule
