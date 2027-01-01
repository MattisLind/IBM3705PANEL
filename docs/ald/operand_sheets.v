// Volume III pp. 72–88. Positive sense data is ORed onto M with
// gated Z. Suppress sense during Z transfers. Spare selectors inactive.
module ald_operands (
    input wire bad_address,
    input wire [17:0] z_n, sar,
    input wire [15:0] sense, force_a,
    input wire [2:0] force_ap,
    input wire complement_ap1_n, block_sdr,
    input wire [2:0] zp_n, sp, set_sdr,
    input wire [1:0] sense_parity, gate_z, sdr_parity_to_a,
    input wire set_op, set_ab, gate_sar, complement_a, shift_right,
    input wire [6:0] gate_sdr,
    input wire shift_0, shift_1, force_one, force_two,
    output wire [17:0] sdr_n, a, a_n,
    output wire [15:0] op_n,
    output wire [6:0] set_b,
    output wire [1:0] op_ok,
    output wire [2:0] sdr_p, ap
);
    wire [1:0] m4, m5, m6, gate_m, sdp;
    wire sdr_xp, sdr_x6;
    wire [1:0] shift_p_n;
    assign sdr_p = {sdr_xp, sdp};
    wire [17:0] shift, direct;
    wire shift_xp, direct_xp, bit0p, bit1p;
    dn001 sheet_dn001 (
        .w2(~gate_z[1]), .w12(set_sdr[1]), .w22(set_op), .w32(z_n[15]), .w42(z_n[14]),
        .w52(z_n[13]), .w62(sense[15]), .w72(sense[14]), .w82(sense[13]), .w304(op_n[13]),
        .w313(op_n[14]), .w343(op_n[15]), .w322(sdr_n[13]), .w329(sdr_n[14]), .w336(sdr_n[15]));
    dn002 sheet_dn002 (
        .w2(1'b1), .w9(~gate_z[1]), .w16(set_sdr[1]), .w23(set_sdr[2]), .w30(set_op),
        .w37(z_n[12]), .w44(z_n[11]), .w51(1'b0), .w58(1'b1), .w65(~m5[1]), .w72(sense[11]),
        .w79(sense[12]), .w203(m4[1]), .w325(op_n[12]), .w348(op_n[11]), .w334(sdr_n[11]),
        .w341(sdr_n[12]));
    dp991 sheet_dp991 (
        .w2(~gate_z[1]), .w12(set_sdr[1]), .w22(set_sdr[2]), .w32(set_op), .w42(z_n[10]),
        .w52(z_n[9]), .w62(1'b1), .w72(sense[10]), .w82(sense[9]), .w111(gate_m[1]), .w203(m6[1]),
        .w217(m5[1]), .w325(op_n[9]), .w332(op_n[10]), .w339(sdr_n[9]), .w346(sdr_n[10]));
    dp992 sheet_dp992 (
        .w2(1'b1), .w5(~shift_0), .w8(bad_address), .w11(~gate_z[1]), .w14(set_sdr[1]), .w17(set_sdr[2]),
        .w20(set_op), .w23(zp_n[1]), .w26(z_n[8]), .w29(op_n[15]), .w32(op_n[14]), .w35(op_n[13]),
        .w38(m4[1]), .w41(op_n[12]), .w44(op_n[11]), .w47(m5[1]), .w50(m6[1]), .w53(gate_m[1]),
        .w56(op_n[10]), .w59(op_n[9]), .w62(1'b1), .w65(1'b1), .w68(sense_parity[1]),
        .w71(sense[8]), .w445(shift_p_n[1]), .w431(op_ok[1]), .w326(op_n[8]), .w346(sdr_n[8]), .w352(sdp[1]));
    dq001 sheet_dq001 (
        .w2(~gate_z[0]), .w11(set_sdr[0]), .w20(set_op), .w29(z_n[7]), .w38(z_n[6]), .w47(z_n[5]),
        .w56(op_n[7]), .w65(sense[7]), .w74(sense[6]), .w83(sense[5]), .w304(op_n[5]),
        .w313(op_n[6]), .w343(op_n[7]), .w322(sdr_n[5]), .w329(sdr_n[6]), .w336(sdr_n[7]));
    dq002 sheet_dq002 (
        .w2(1'b1), .w8(~gate_z[0]), .w14(set_sdr[0]), .w20(set_sdr[2]), .w26(set_op),
        .w32(z_n[4]), .w38(z_n[3]), .w44(1'b1), .w50(1'b1), .w56(1'b1), .w62(op_n[3]),
        .w68(~m5[0]), .w74(1'b1), .w80(sense[3]), .w86(sense[4]), .w203(m4[0]), .w325(op_n[4]),
        .w348(op_n[3]), .w334(sdr_n[3]), .w341(sdr_n[4]));
    dr991 sheet_dr991 (
        .w2(~gate_z[0]), .w12(set_sdr[0]), .w22(set_sdr[2]), .w32(set_op), .w42(z_n[17]),
        .w52(z_n[2]), .w62(z_n[1]), .w72(sense[2]), .w82(sense[1]), .w111(gate_m[0]),
        .w203(m6[0]), .w217(m5[0]), .w325(op_n[1]), .w332(op_n[2]), .w339(sdr_n[1]),
        .w346(sdr_n[2]), .w504(sdr_n[17]), .w505(sdr_x6));
    dr992 sheet_dr992 (
        .w2(1'b1), .w5(~shift_1), .w8(bad_address), .w11(~gate_z[0]), .w14(set_sdr[0]), .w17(set_sdr[2]),
        .w20(set_op), .w23(z_n[16]), .w26(zp_n[2]), .w29(zp_n[0]), .w32(z_n[0]), .w35(op_n[7]),
        .w38(op_n[6]), .w41(op_n[5]), .w44(m4[0]), .w47(op_n[4]), .w50(op_n[3]), .w53(m5[0]),
        .w56(m6[0]), .w59(gate_m[0]), .w62(op_n[2]), .w65(op_n[1]), .w68(sense_parity[0]),
        .w71(sense[0]), .w445(shift_p_n[0]), .w431(op_ok[0]), .w326(op_n[0]), .w346(sdr_n[0]), .w352(sdp[0]), .w505(sdr_xp),
        .w518(sdr_n[16]));

    // The shift inputs for IBM bits 0.0 and 1.0 are external (C sheets).
    // Independent gate lines support immediate fields and partial operands.
    dn003 sheet_dn003 (
        .w2(~gate_sdr[5]), .w12(~shift_0), .w22(~shift_right), .w32(sdr_n[15]), .w42(sdr_n[14]),
        .w52(sdr_n[13]), .w62(sdr_n[12]), .w72(sdr_n[11]), .w104(shift[15]), .w111(direct[11]),
        .w118(direct[12]), .w125(direct[13]), .w132(direct[14]), .w139(direct[15]),
        .w146(shift[11]), .w153(shift[12]), .w160(shift[13]), .w167(shift[14]));
    dp994 sheet_dp994 (
        .w2(1'b1), .w8(1'b0), .w14(~gate_sdr[4]), .w20(~shift_right), .w26(sdr_n[11]), .w32(1'b1),
        .w38(1'b1), .w44(sdr_n[10]), .w50(sdr_n[9]), .w56(1'b0), .w62(1'b1), .w68(sdr_n[8]),
        .w74(1'b0), .w80(1'b1), .w86(shift_p_n[1]), .w149(direct[8]), .w156(direct[9]), .w163(direct[10]),
        .w170(bit0p), .w177(shift[8]), .w184(shift[9]), .w212(shift[10]));
    dq003 sheet_dq003 (
        .w2(~gate_sdr[3]), .w12(~gate_sdr[2]), .w22(~shift_1), .w32(~shift_right), .w42(sdr_n[7]),
        .w52(sdr_n[6]), .w62(sdr_n[5]), .w72(sdr_n[4]), .w82(sdr_n[3]), .w104(direct[7]),
        .w111(shift[3]), .w118(shift[4]), .w125(shift[5]), .w132(shift[6]), .w139(shift[7]),
        .w146(direct[3]), .w153(direct[4]), .w160(direct[5]), .w167(direct[6]));
    dr994 sheet_dr994 (
        .w2(block_sdr), .w7(~gate_sdr[1]), .w12(~gate_sdr[0]), .w17(~gate_sdr[6]), .w22(~gate_sdr[2]),
        .w27(~shift_right), .w32(sdr_n[3]), .w37(1'b1), .w42(1'b1), .w47(sdr_n[2]),
        .w52(sdr_n[1]), .w57(sdr_n[17]), .w62(sdr_x6), .w67(sdr_n[0]), .w72(sdr_n[16]),
        .w77(sdr_xp), .w82(shift_p_n[0]), .w104(direct[2]), .w127(direct[17]), .w134(direct[16]),
        .w141(direct[0]), .w148(direct[1]), .w155(direct_xp), .w170(shift[16]), .w176(shift_xp),
        .w186(bit1p), .w204(shift[0]), .w211(shift[1]), .w218(shift[2]));

    // A-register sheets, pp. 11, 20, 30, 40, 49, 56, 66. Each also
    // produces the matching B hold strobe. Constant controls enter DM005.
    df975 sheet_df975 (
        .w2(1'b1), .w8(~complement_a), .w14(~set_ab), .w20(force_ap[2]), .w26(~gate_sar), .w32(~sp[2]),
        .w38(~sar[17]), .w44(~sar[16]), .w50(shift_xp), .w56(direct_xp), .w62(shift[16]),
        .w68(direct[16]), .w74(direct[17]), .w80(1'b0), .w125(set_b[0]), .w303(a_n[16]),
        .w304(a[16]), .w312(a_n[17]), .w313(a[17]), .w321(ap[2]));
    dg975 sheet_dg975 (
        .w2(1'b1), .w7(~complement_a), .w12(~set_ab), .w17(force_a[15]), .w22(force_a[14]),
        .w27(force_ap[1]), .w32(sdr_parity_to_a[1]), .w37(~gate_sar), .w42(~sp[1]), .w47(~sar[15]), .w52(~sar[14]),
        .w57(shift[15]), .w62(direct[15]), .w67(shift[14]), .w72(direct[14]), .w77(bit0p),
        .w125(set_b[1]), .w303(a_n[14]), .w304(a[14]), .w312(a_n[15]), .w313(a[15]), .w321(ap[1]));
    dk975 sheet_dk975 (
        .w2(~complement_a), .w7(~set_ab), .w12(1'b0), .w17(force_a[7]), .w22(force_a[6]),
        .w27(force_ap[0]), .w32(sdr_parity_to_a[0]), .w37(~gate_sar), .w42(complement_ap1_n), .w47(~sp[0]), .w52(~sar[7]),
        .w57(~sar[6]), .w62(shift[7]), .w67(direct[7]), .w72(shift[6]), .w77(direct[6]),
        .w82(bit1p), .w125(set_b[4]), .w303(a_n[6]), .w304(a[6]), .w312(a_n[7]), .w313(a[7]),
        .w321(ap[0]));
    dh015 sheet_dh015 (
        .w2(~complement_a), .w8(~set_ab), .w14(force_a[13]), .w20(force_a[12]), .w26(force_a[11]),
        .w32(~gate_sar), .w38(~sar[13]), .w44(~sar[12]), .w50(~sar[11]), .w56(shift[13]),
        .w62(direct[13]), .w68(shift[12]), .w74(direct[12]), .w80(shift[11]), .w86(direct[11]),
        .w125(set_b[2]), .w303(a_n[11]), .w304(a[11]), .w312(a_n[12]), .w313(a[12]),
        .w321(a_n[13]), .w322(a[13]));
    dj015 sheet_dj015 (
        .w2(~complement_a), .w8(~set_ab), .w14(force_a[10]), .w20(force_a[9]), .w26(force_a[8]),
        .w32(~gate_sar), .w38(~sar[10]), .w44(~sar[9]), .w50(~sar[8]), .w56(shift[10]),
        .w62(direct[10]), .w68(shift[9]), .w74(direct[9]), .w80(shift[8]), .w86(direct[8]),
        .w125(set_b[3]), .w303(a_n[8]), .w304(a[8]), .w312(a_n[9]), .w313(a[9]), .w321(a_n[10]),
        .w322(a[10]));
    dl005 sheet_dl005 (
        .w2(~complement_a), .w8(~set_ab), .w14(force_a[5]), .w20(force_a[4]), .w26(force_a[3]),
        .w32(~gate_sar), .w38(~sar[5]), .w44(~sar[4]), .w50(~sar[3]), .w56(shift[5]),
        .w62(direct[5]), .w68(shift[4]), .w74(direct[4]), .w80(shift[3]), .w86(direct[3]),
        .w125(set_b[5]), .w303(a_n[3]), .w304(a[3]), .w312(a_n[4]), .w313(a[4]), .w321(a_n[5]),
        .w322(a[5]));
    dm005 sheet_dm005 (
        .w2(~complement_a), .w7(~set_ab), .w12(force_two), .w17(force_one), .w22(force_a[2]),
        .w27(force_a[1]), .w32(force_a[0]), .w37(~gate_sar), .w42(1'b0), .w47(~sar[2]),
        .w52(~sar[1]), .w57(~sar[0]), .w62(shift[2]), .w67(direct[2]), .w72(shift[1]),
        .w77(direct[1]), .w82(shift[0]), .w87(direct[0]), .w125(set_b[6]), .w303(a_n[0]),
        .w304(a[0]), .w312(a_n[1]), .w313(a[1]), .w321(a_n[2]), .w322(a[2]));
endmodule
