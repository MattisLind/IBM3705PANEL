// Volume III. The paired adders compute both possible sums in each
// two- or three-bit group. The lookahead cards drive Z selection.
// Controls are raw gate levels, ordered X, IBM byte 0, IBM byte 1.
module ald_alu (
    input wire force_a_error, force_z_error,
    input wire [17:0] a, a_n, b_n, b0, b1,
    input wire [2:0] ap, bp_n, alu_and, alu_or, alu_add, set_z,
    input wire [6:0] tie_up,
    input wire carry_in, exclusive_or_all, cross_lo_hi, cross_hi_lo, gate_tar,
    output wire [17:0] z_n,
    output wire [1:0] z_byte_p_n,
    output wire [2:0] zp_n, zero_n, carry_hold, check_error,
    output wire [2:0] b_check_pins,
    output wire [6:0] carry
);
    wire [17:0] c0, c1, s0, s1, x;
    wire [6:0] select1_n, carry_n;
    wire [2:0] select2_n;
    wire [1:0] propagate_n, generate_n, alu1p_n;
    wire [6:0] add_n;
    wire [3:0] prediction_n, add_error, a_check, b_check;
    wire [2:0] a_error;
    wire [3:0] nonzero;
    // s0 and s1 are negative sum outputs. x is positive.

    df008 sheet_df008 (
        .w2(alu_and[2]), .w12(alu_or[2]), .w22(alu_add[2]), .w32(b1[17]), .w42(b0[17]),
        .w52(c0[16]), .w62(c1[16]), .w72(a[17]), .w117(c1[17]), .w124(c0[17]), .w204(x[17]),
        .w304(s0[17]), .w311(s1[17]));
    df009 sheet_df009 (
        .w2(alu_and[2]), .w12(alu_or[2]), .w22(alu_add[2]), .w32(b1[16]), .w42(b0[16]),
        .w52(tie_up[0]), .w62(1'b0), .w72(a[16]), .w117(c1[16]), .w124(c0[16]), .w217(x[16]),
        .w304(s1[16]), .w311(s0[16]));
    dg008 sheet_dg008 (
        .w2(alu_and[1]), .w12(alu_or[1]), .w22(alu_add[1]), .w32(b1[15]), .w42(b0[15]),
        .w52(c0[14]), .w62(c1[14]), .w72(a[15]), .w117(c1[15]), .w124(c0[15]), .w204(x[15]),
        .w304(s0[15]), .w311(s1[15]));
    dg009 sheet_dg009 (
        .w2(alu_and[1]), .w12(alu_or[1]), .w22(alu_add[1]), .w32(b1[14]), .w42(b0[14]),
        .w52(tie_up[1]), .w62(1'b0), .w72(a[14]), .w117(c1[14]), .w124(c0[14]), .w217(x[14]),
        .w304(s1[14]), .w311(s0[14]));
    dh008 sheet_dh008 (
        .w2(alu_and[1]), .w12(alu_or[1]), .w22(alu_add[1]), .w32(b1[13]), .w42(b0[13]),
        .w52(c0[12]), .w62(c1[12]), .w72(a[13]), .w117(c1[13]), .w124(c0[13]), .w204(x[13]),
        .w304(s0[13]), .w311(s1[13]));
    dh009 sheet_dh009 (
        .w2(alu_and[1]), .w12(alu_or[1]), .w22(alu_add[1]), .w32(b1[12]), .w42(b0[12]),
        .w52(c0[11]), .w62(c1[11]), .w72(a[12]), .w117(c1[12]), .w124(c0[12]), .w204(x[12]),
        .w304(s0[12]), .w311(s1[12]));
    dh010 sheet_dh010 (
        .w2(alu_and[1]), .w12(alu_or[1]), .w22(alu_add[1]), .w32(b1[11]), .w42(b0[11]),
        .w52(tie_up[2]), .w62(1'b0), .w72(a[11]), .w117(c1[11]), .w124(c0[11]), .w217(x[11]),
        .w304(s1[11]), .w311(s0[11]));
    dj008 sheet_dj008 (
        .w2(alu_and[1]), .w12(alu_or[1]), .w22(alu_add[1]), .w32(b1[10]), .w42(b0[10]),
        .w52(c0[9]), .w62(c1[9]), .w72(a[10]), .w117(c1[10]), .w124(c0[10]), .w204(x[10]),
        .w304(s0[10]), .w311(s1[10]));
    dj009 sheet_dj009 (
        .w2(alu_and[1]), .w12(alu_or[1]), .w22(alu_add[1]), .w32(b1[9]), .w42(b0[9]), .w52(c0[8]),
        .w62(c1[8]), .w72(a[9]), .w117(c1[9]), .w124(c0[9]), .w204(x[9]), .w304(s0[9]),
        .w311(s1[9]));
    dj010 sheet_dj010 (
        .w2(alu_and[1]), .w12(alu_or[1]), .w22(alu_add[1]), .w32(b1[8]), .w42(b0[8]),
        .w52(tie_up[3]), .w62(1'b0), .w72(a[8]), .w117(c1[8]), .w124(c0[8]), .w217(x[8]),
        .w304(s1[8]), .w311(s0[8]));
    dk008 sheet_dk008 (
        .w2(alu_and[0]), .w12(alu_or[0]), .w22(alu_add[0]), .w32(b1[7]), .w42(b0[7]), .w52(c0[6]),
        .w62(c1[6]), .w72(a[7]), .w117(c1[7]), .w124(c0[7]), .w204(x[7]), .w304(s0[7]),
        .w311(s1[7]));
    dk009 sheet_dk009 (
        .w2(alu_and[0]), .w12(alu_or[0]), .w22(alu_add[0]), .w32(b1[6]), .w42(b0[6]),
        .w52(tie_up[4]), .w62(1'b0), .w72(a[6]), .w117(c1[6]), .w124(c0[6]), .w217(x[6]),
        .w304(s1[6]), .w311(s0[6]));
    dl008 sheet_dl008 (
        .w2(alu_and[0]), .w12(alu_or[0]), .w22(alu_add[0]), .w32(b1[5]), .w42(b0[5]), .w52(a[5]),
        .w62(c0[4]), .w72(c1[4]), .w117(c0[5]), .w124(c1[5]), .w217(x[5]), .w304(s1[5]),
        .w311(s0[5]));
    dl009 sheet_dl009 (
        .w2(alu_and[0]), .w12(alu_or[0]), .w22(alu_add[0]), .w32(b1[4]), .w42(b0[4]), .w52(a[4]),
        .w62(c0[3]), .w72(c1[3]), .w117(c0[4]), .w124(c1[4]), .w217(x[4]), .w304(s1[4]),
        .w311(s0[4]));
    dl010 sheet_dl010 (
        .w2(alu_and[0]), .w12(alu_or[0]), .w22(alu_add[0]), .w32(b1[3]), .w42(b0[3]),
        .w52(tie_up[5]), .w62(a[3]), .w72(1'b0), .w117(c1[3]), .w124(c0[3]), .w217(x[3]),
        .w304(s1[3]), .w311(s0[3]));
    dm008 sheet_dm008 (
        .w2(alu_and[0]), .w12(alu_or[0]), .w22(alu_add[0]), .w32(b1[2]), .w42(b0[2]), .w52(a[2]),
        .w62(c0[1]), .w72(c1[1]), .w117(c0[2]), .w124(c1[2]), .w217(x[2]), .w304(s1[2]),
        .w311(s0[2]));
    dm009 sheet_dm009 (
        .w2(alu_and[0]), .w12(alu_or[0]), .w22(alu_add[0]), .w32(b1[1]), .w42(b0[1]), .w52(a[1]),
        .w62(c0[0]), .w72(c1[0]), .w117(c0[1]), .w124(c1[1]), .w217(x[1]), .w304(s1[1]),
        .w311(s0[1]));
    dm010 sheet_dm010 (
        .w2(alu_and[0]), .w12(alu_or[0]), .w22(alu_add[0]), .w32(b1[0]), .w42(b0[0]),
        .w52(tie_up[6]), .w62(a[0]), .w72(1'b0), .w117(c1[0]), .w124(c0[0]), .w217(x[0]),
        .w304(s1[0]), .w311(s0[0]));

    // Carry order from low to high is DM, DL, DK, DJ, DH, DG, DF.
    // The undrawn DF977 input w2 is inactive. w62 is FLOAT (low).
    dm007 sheet_dm007 (
        .w2(~carry_in), .w12(b_n[2]), .w22(b_n[1]), .w32(b_n[0]), .w42(a_n[2]), .w52(a_n[1]),
        .w62(a_n[0]), .w204(carry_n[6]), .w205(carry[6]));
    dl007 sheet_dl007 (
        .w2(b_n[5]), .w12(b_n[4]), .w22(b_n[3]), .w32(a_n[5]), .w42(a_n[4]), .w52(a_n[3]),
        .w62(carry_n[6]), .w139(propagate_n[0]), .w204(carry_n[5]), .w205(carry[5]),
        .w232(generate_n[0]));
    dk977 sheet_dk977 (
        .w2(set_z[0]), .w12(b_n[7]), .w22(b_n[6]), .w32(a_n[7]), .w42(a_n[6]),
        .w52(propagate_n[0]), .w62(generate_n[0]), .w72(carry_n[5]), .w204(carry_n[4]),
        .w205(carry[4]), .w305(carry_hold[0]));
    dj017 sheet_dj017 (
        .w2(b_n[10]), .w12(b_n[9]), .w22(b_n[8]), .w32(a_n[10]), .w42(a_n[9]), .w52(a_n[8]),
        .w62(carry_n[4]), .w204(carry_n[3]), .w205(carry[3]));
    dh017 sheet_dh017 (
        .w2(b_n[13]), .w12(b_n[12]), .w22(b_n[11]), .w32(a_n[13]), .w42(a_n[12]), .w52(a_n[11]),
        .w62(carry_n[3]), .w139(propagate_n[1]), .w204(carry_n[2]), .w205(carry[2]),
        .w232(generate_n[1]));
    dg977 sheet_dg977 (
        .w2(set_z[1]), .w12(b_n[15]), .w22(b_n[14]), .w32(a_n[15]), .w42(a_n[14]),
        .w52(propagate_n[1]), .w62(generate_n[1]), .w72(carry_n[2]), .w304(carry_n[1]),
        .w305(carry[1]), .w406(carry_hold[1]));
    df977 sheet_df977 (
        .w2(1'b1), .w12(set_z[2]), .w22(b_n[17]), .w32(b_n[16]), .w42(a_n[17]), .w52(a_n[16]),
        .w62(1'b0), .w72(carry_n[1]), .w302(carry_n[0]), .w303(carry[0]), .w406(carry_hold[2]));

    // Byte checks and group selectors. Parity force lines are inactive.
    df976 sheet_df976 (
        .w2(1'b1), .w5(exclusive_or_all), .w8(force_z_error), .w11(~gate_tar), .w14(bp_n[2]),
        .w17(tie_up[0]), .w20(c0[17]), .w23(c1[17]), .w26(s0[17]), .w29(s1[17]), .w32(s0[16]),
        .w35(s1[16]), .w38(add_n[0]), .w41(z_n[17]), .w44(z_n[16]), .w47(a_error[2]), .w50(ap[2]),
        .w53(1'b1), .w56(1'b1), .w59(1'b0), .w62(1'b0), .w65(1'b0), .w68(1'b0), .w71(1'b0),
        .w74(1'b0), .w77(carry[0]), .w80(carry_n[1]), .w83(carry[1]), .w150(select2_n[2]),
        .w157(select1_n[0]), .w238(zp_n[2]), .w403(check_error[2]));
    dg976 sheet_dg976 (
        .w2(exclusive_or_all), .w5(~cross_lo_hi), .w8(force_z_error), .w11(~gate_tar), .w14(bp_n[1]),
        .w17(tie_up[1]), .w20(c0[15]), .w23(c1[15]), .w26(s0[15]), .w29(s1[15]), .w32(s0[14]),
        .w35(s1[14]), .w38(add_n[1]), .w41(z_n[15]), .w44(z_n[14]), .w47(a_error[1]), .w50(ap[1]),
        .w53(carry[1]), .w56(z_n[13]), .w59(z_n[12]), .w62(z_n[11]), .w65(prediction_n[3]),
        .w68(add_error[3]), .w71(carry_n[2]), .w74(carry[2]), .w77(z_n[10]), .w80(z_n[9]),
        .w83(z_n[8]), .w86(add_error[2]), .w89(alu1p_n[0]), .w146(select2_n[1]),
        .w153(select1_n[1]), .w218(alu1p_n[1]), .w238(zp_n[1]), .w239(z_byte_p_n[1]), .w403(check_error[1]));
    dh016 sheet_dh016 (
        .w2(~cross_lo_hi), .w6(b0[13]), .w10(b0[12]), .w14(b0[11]), .w18(c0[13]), .w22(c1[13]),
        .w26(s0[13]), .w30(s1[13]), .w34(s0[12]), .w38(s1[12]), .w42(s0[11]), .w46(s1[11]),
        .w50(add_n[2]), .w54(a[13]), .w58(a[12]), .w62(a[11]), .w66(carry[2]),
        .w70(prediction_n[2]), .w74(a_check[2]), .w78(b_check[2]), .w82(carry_n[3]),
        .w86(carry[3]), .w125(a_check[3]), .w134(select1_n[2]), .w143(b_check[3]),
        .w204(prediction_n[3]), .w214(add_error[3]));
    dj016 sheet_dj016 (
        .w2(~cross_lo_hi), .w6(force_a_error), .w10(tie_up[1]), .w14(b0[10]), .w18(b0[9]), .w22(b0[8]),
        .w26(c0[10]), .w30(c1[10]), .w34(s0[10]), .w38(s1[10]), .w42(s0[9]), .w46(s1[9]),
        .w50(s0[8]), .w54(s1[8]), .w58(add_n[3]), .w62(a[10]), .w66(a[9]), .w70(a[8]),
        .w74(carry[3]), .w78(carry_n[4]), .w82(carry[4]), .w126(select1_n[3]), .w135(b_check[2]),
        .w144(a_check[2]), .w204(add_error[2]), .w222(prediction_n[2]));
    dk976 sheet_dk976 (
        .w2(exclusive_or_all), .w5(~cross_hi_lo), .w8(force_z_error), .w11(~gate_tar), .w14(alu1p_n[1]),
        .w17(bp_n[0]), .w20(tie_up[4]), .w23(c0[7]), .w26(c1[7]), .w29(s0[7]), .w32(s1[7]),
        .w35(s0[6]), .w38(s1[6]), .w41(add_n[4]), .w44(z_n[7]), .w47(z_n[6]), .w50(a_error[0]),
        .w53(ap[0]), .w56(carry[4]), .w59(z_n[5]), .w62(z_n[4]), .w65(z_n[3]),
        .w68(prediction_n[1]), .w71(add_error[1]), .w74(carry_n[5]), .w77(carry[5]), .w80(z_n[2]),
        .w83(z_n[1]), .w86(z_n[0]), .w89(add_error[0]), .w143(select2_n[0]), .w153(select1_n[4]),
        .w217(alu1p_n[0]), .w245(zp_n[0]), .w246(z_byte_p_n[0]), .w404(check_error[0]));
    dl006 sheet_dl006 (
        .w2(~cross_hi_lo), .w6(b0[5]), .w10(b0[4]), .w14(b0[3]), .w18(add_n[5]), .w22(a[5]),
        .w26(a[4]), .w30(a[3]), .w34(carry[5]), .w38(c0[5]), .w42(c1[5]), .w46(s0[5]),
        .w50(s1[5]), .w54(s0[4]), .w58(s1[4]), .w62(s0[3]), .w66(s1[3]), .w70(prediction_n[0]),
        .w74(a_check[0]), .w78(b_check[0]), .w82(carry_n[6]), .w86(carry[6]), .w126(b_check[1]),
        .w135(select1_n[5]), .w144(a_check[1]), .w204(add_error[1]), .w222(prediction_n[1]));
    dm006 sheet_dm006 (
        .w2(~cross_hi_lo), .w6(~carry_in), .w10(carry_in), .w14(force_a_error), .w18(tie_up[4]),
        .w22(b0[2]), .w26(b0[1]), .w30(b0[0]), .w34(add_n[6]), .w38(a[2]), .w42(a[1]), .w46(a[0]),
        .w50(carry[6]), .w54(c0[2]), .w58(c1[2]), .w62(s0[2]), .w66(s1[2]), .w70(s0[1]),
        .w74(s1[1]), .w78(s0[0]), .w82(s1[0]), .w125(select1_n[6]), .w134(b_check[0]),
        .w143(a_check[0]), .w204(prediction_n[0]), .w214(add_error[0]));

    // Z holds, byte crossing and zero detection. zero_n is low for zero.
    df974 sheet_df974 (
        .w2(alu_add[2]), .w6(set_z[2]), .w10(force_a_error), .w14(bp_n[2]), .w18(b_n[17]), .w22(b0[16]),
        .w26(x[17]), .w30(s0[17]), .w34(s1[17]), .w38(x[16]), .w42(s0[16]), .w46(s1[16]),
        .w50(1'b1), .w54(1'b0), .w58(1'b0), .w62(1'b0), .w66(ap[2]), .w70(a[17]), .w74(a[16]),
        .w78(select2_n[2]), .w82(select1_n[0]), .w121(b_check_pins[2]), .w115(add_n[0]), .w130(a_error[2]),
        .w212(z_n[17]), .w218(z_n[16]), .w304(zero_n[2]));
    dg974 sheet_dg974 (
        .w2(alu_add[1]), .w6(set_z[1]), .w10(bp_n[1]), .w14(b_n[15]), .w18(b0[14]), .w22(x[15]),
        .w26(s0[15]), .w30(s1[15]), .w34(x[14]), .w38(s0[14]), .w42(s1[14]), .w46(ap[1]),
        .w50(a[15]), .w54(a[14]), .w58(select2_n[1]), .w62(select1_n[1]), .w66(nonzero[3]),
        .w70(a_check[3]), .w74(b_check[3]), .w78(nonzero[2]), .w82(s0[7]), .w86(s0[6]),
        .w130(b_check_pins[1]), .w121(a_error[1]), .w139(add_n[1]), .w212(z_n[15]), .w218(z_n[14]), .w304(zero_n[1]));
    dk974 sheet_dk974 (
        .w2(alu_add[0]), .w6(set_z[0]), .w10(s0[15]), .w14(s0[14]), .w18(bp_n[0]), .w22(b_n[7]),
        .w26(b0[6]), .w30(x[7]), .w34(s0[7]), .w38(s1[7]), .w42(x[6]), .w46(s0[6]), .w50(s1[6]),
        .w54(ap[0]), .w58(a[7]), .w62(a[6]), .w66(select2_n[0]), .w70(select1_n[4]),
        .w74(nonzero[1]), .w78(a_check[1]), .w82(b_check[1]), .w86(nonzero[0]), .w121(add_n[4]),
        .w137(b_check_pins[0]), .w128(a_error[0]), .w212(z_n[7]), .w218(z_n[6]), .w304(zero_n[0]));
    dh014 sheet_dh014 (
        .w2(alu_add[1]), .w7(set_z[1]), .w12(select2_n[1]), .w17(x[13]), .w22(s0[13]),
        .w27(s1[13]), .w32(x[12]), .w37(s0[12]), .w42(s1[12]), .w47(x[11]), .w52(s0[11]),
        .w57(s1[11]), .w62(select1_n[2]), .w67(s0[5]), .w72(s0[4]), .w77(s0[3]), .w126(add_n[2]),
        .w212(z_n[13]), .w219(z_n[12]), .w237(z_n[11]), .w304(nonzero[3]));
    dj014 sheet_dj014 (
        .w2(alu_add[1]), .w7(set_z[1]), .w12(select2_n[1]), .w17(x[10]), .w22(s0[10]),
        .w27(s1[10]), .w32(x[9]), .w37(s0[9]), .w42(s1[9]), .w47(x[8]), .w52(s0[8]), .w57(s1[8]),
        .w62(select1_n[3]), .w67(s0[2]), .w72(s0[1]), .w77(s0[0]), .w126(add_n[3]),
        .w212(z_n[10]), .w219(z_n[9]), .w237(z_n[8]), .w304(nonzero[2]));
    dl004 sheet_dl004 (
        .w2(alu_add[0]), .w7(set_z[0]), .w12(s0[13]), .w17(s0[12]), .w22(s0[11]),
        .w27(select2_n[0]), .w32(select1_n[5]), .w37(x[5]), .w42(s0[5]), .w47(s1[5]), .w52(x[4]),
        .w57(s0[4]), .w62(s1[4]), .w67(x[3]), .w72(s0[3]), .w77(s1[3]), .w126(add_n[5]),
        .w212(z_n[5]), .w219(z_n[4]), .w237(z_n[3]), .w304(nonzero[1]));
    dm004 sheet_dm004 (
        .w2(alu_add[0]), .w7(set_z[0]), .w12(s0[10]), .w17(s0[9]), .w22(s0[8]),
        .w27(select2_n[0]), .w32(select1_n[6]), .w37(x[2]), .w42(s0[2]), .w47(s1[2]), .w52(x[1]),
        .w57(s0[1]), .w62(s1[1]), .w67(x[0]), .w72(s0[0]), .w77(s1[0]), .w126(add_n[6]),
        .w212(z_n[2]), .w219(z_n[1]), .w237(z_n[0]), .w304(nonzero[0]));
endmodule
