// Volume III pp. 5, 14, 23, 33, 43, 53 and 63.
// The five CC006 lines select groups 1+2, 1+3 and register subsets
// 0123, 0145, 0246 (low true). Each sheet complements them internally.
// B0 and B1 are the parallel ALU feeds. CK002 drives the B1 mask.
module ald_local_store (
    input wire [7:0] force_b,
    input wire [4:0] ls_address,
    input wire write_ls_n, gate_y, set_lar, gate_lar,
    input wire [6:0] set_b,
    input wire [17:0] z_n, y_n, sar,
    input wire [2:0] z_parity_n, y_parity_n,
    output wire [17:0] b_n, b0, b1, lar,
    output wire [2:0] b_parity_n,
    output wire [6:0] tie_up
);
    df002 sheet_df002 (
        .w2(1'b0), .w6(ls_address[4]), .w10(ls_address[3]), .w14(ls_address[2]), .w18(write_ls_n),
        .w22(ls_address[1]), .w26(ls_address[0]), .w30(force_b[0]), .w34(force_b[1]), .w38(~gate_lar),
        .w42(set_lar), .w46(~gate_y), .w50(1'b0), .w54(y_parity_n[2]), .w58(y_n[17]),
        .w62(y_n[16]), .w66(~sar[17]), .w70(~sar[16]), .w74(z_n[17]), .w78(z_n[16]),
        .w82(set_b[0]), .w86(z_parity_n[2]), .w239(lar[16]), .w246(lar[17]), .w311(b_parity_n[2]),
        .w314(b_n[17]), .w317(b_n[16]), .w404(b0[16]), .w418(b0[17]), .w425(b1[16]),
        .w432(b1[17]), .w452(tie_up[0]));
    dg002 sheet_dg002 (
        .w2(1'b0), .w6(ls_address[4]), .w10(ls_address[3]), .w14(ls_address[2]), .w18(write_ls_n),
        .w22(ls_address[1]), .w26(ls_address[0]), .w30(force_b[6]), .w34(force_b[7]), .w38(~gate_lar),
        .w42(set_lar), .w46(~gate_y), .w50(1'b0), .w54(y_parity_n[1]), .w58(y_n[15]),
        .w62(y_n[14]), .w66(~sar[15]), .w70(~sar[14]), .w74(z_n[15]), .w78(z_n[14]),
        .w82(set_b[1]), .w86(z_parity_n[1]), .w239(lar[14]), .w246(lar[15]), .w311(b_parity_n[1]),
        .w314(b_n[15]), .w317(b_n[14]), .w404(b0[14]), .w418(b0[15]), .w425(b1[14]),
        .w432(b1[15]), .w452(tie_up[1]));
    dh002 sheet_dh002 (
        .w2(ls_address[4]), .w5(ls_address[3]), .w8(ls_address[2]), .w11(write_ls_n),
        .w14(ls_address[1]), .w17(ls_address[0]), .w20(force_b[3]), .w23(force_b[4]), .w26(force_b[5]),
        .w29(~gate_lar), .w32(set_lar), .w35(~gate_y), .w38(1'b0), .w41(1'b0), .w44(y_n[13]),
        .w47(y_n[12]), .w50(y_n[11]), .w53(~sar[13]), .w56(~sar[12]), .w59(~sar[11]),
        .w62(z_n[13]), .w65(z_n[12]), .w68(z_n[11]), .w71(set_b[2]), .w253(lar[11]),
        .w260(lar[12]), .w267(lar[13]), .w311(b_n[13]), .w314(b_n[12]), .w317(b_n[11]),
        .w404(b0[11]), .w418(b0[12]), .w425(b0[13]), .w432(b1[11]), .w439(b1[12]), .w446(b1[13]),
        .w473(tie_up[2]));
    dj002 sheet_dj002 (
        .w2(ls_address[4]), .w5(ls_address[3]), .w8(ls_address[2]), .w11(write_ls_n),
        .w14(ls_address[1]), .w17(ls_address[0]), .w20(force_b[0]), .w23(force_b[1]), .w26(force_b[2]),
        .w29(~gate_lar), .w32(set_lar), .w35(~gate_y), .w38(1'b0), .w41(1'b0), .w44(y_n[10]),
        .w47(y_n[9]), .w50(y_n[8]), .w53(~sar[10]), .w56(~sar[9]), .w59(~sar[8]), .w62(z_n[10]),
        .w65(z_n[9]), .w68(z_n[8]), .w71(set_b[3]), .w253(lar[8]), .w260(lar[9]), .w267(lar[10]),
        .w311(b_n[10]), .w314(b_n[9]), .w317(b_n[8]), .w404(b0[8]), .w418(b0[9]), .w425(b0[10]),
        .w432(b1[8]), .w439(b1[9]), .w446(b1[10]), .w473(tie_up[3]));
    dk002 sheet_dk002 (
        .w2(1'b0), .w6(ls_address[4]), .w10(ls_address[3]), .w14(ls_address[2]), .w18(write_ls_n),
        .w22(ls_address[1]), .w26(ls_address[0]), .w30(force_b[6]), .w34(force_b[7]), .w38(~gate_lar),
        .w42(set_lar), .w46(~gate_y), .w50(1'b0), .w54(y_parity_n[0]), .w58(y_n[7]), .w62(y_n[6]),
        .w66(~sar[7]), .w70(~sar[6]), .w74(z_n[7]), .w78(z_n[6]), .w82(set_b[4]),
        .w86(z_parity_n[0]), .w239(lar[6]), .w246(lar[7]), .w311(b_parity_n[0]), .w314(b_n[7]),
        .w317(b_n[6]), .w404(b0[6]), .w418(b0[7]), .w425(b1[6]), .w432(b1[7]), .w452(tie_up[4]));
    dl002 sheet_dl002 (
        .w2(ls_address[4]), .w5(ls_address[3]), .w8(ls_address[2]), .w11(write_ls_n),
        .w14(ls_address[1]), .w17(ls_address[0]), .w20(force_b[3]), .w23(force_b[4]), .w26(force_b[5]),
        .w29(~gate_lar), .w32(set_lar), .w35(~gate_y), .w38(y_n[5]), .w41(y_n[4]), .w44(y_n[3]),
        .w47(~sar[5]), .w50(~sar[4]), .w53(~sar[3]), .w56(1'b0), .w59(1'b0), .w62(z_n[5]),
        .w65(z_n[4]), .w68(z_n[3]), .w71(set_b[5]), .w253(lar[3]), .w260(lar[4]), .w267(lar[5]),
        .w311(b_n[5]), .w314(b_n[4]), .w317(b_n[3]), .w404(b0[3]), .w418(b0[4]), .w425(b0[5]),
        .w432(b1[3]), .w439(b1[4]), .w446(b1[5]), .w473(tie_up[5]));
    dm002 sheet_dm002 (
        .w2(ls_address[4]), .w5(ls_address[3]), .w8(ls_address[2]), .w11(write_ls_n),
        .w14(ls_address[1]), .w17(ls_address[0]), .w20(force_b[0]), .w23(force_b[1]), .w26(force_b[2]),
        .w29(~gate_lar), .w32(set_lar), .w35(~gate_y), .w38(y_n[2]), .w41(y_n[1]), .w44(y_n[0]),
        .w47(~sar[2]), .w50(~sar[1]), .w53(~sar[0]), .w56(1'b0), .w59(1'b0), .w62(z_n[2]),
        .w65(z_n[1]), .w68(z_n[0]), .w71(set_b[6]), .w253(lar[0]), .w260(lar[1]), .w267(lar[2]),
        .w311(b_n[2]), .w314(b_n[1]), .w317(b_n[0]), .w404(b0[0]), .w418(b0[1]), .w425(b0[2]),
        .w432(b1[0]), .w439(b1[1]), .w446(b1[2]), .w473(tie_up[6]));
endmodule
