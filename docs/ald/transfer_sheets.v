// Volume III pp. 9, 18, 28, 38, 47, 52 and 62.
// Select ADBUS or TAR for Y. CCU INDATA and INBUS are disabled.
module ald_transfer (
    input wire [17:0] adbus, z_n,
    input wire [2:0] zp_n,
    input wire gate_tar, set_tar, set_sar,
    output wire [17:0] tar_n, y_n, sar,
    output wire [2:0] yp_n, sp
);
    wire [2:0] adp = {~^adbus[17:16], ~^adbus[15:8], ~^adbus[7:0]};
    df971 sheet_df971 (
        .w2(adp[2]), .w7(adbus[17]), .w12(adbus[16]), .w17(gate_tar), .w22(1'b1), .w27(1'b1),
        .w32(~gate_tar), .w37(set_tar), .w42(set_sar), .w47(1'b0), .w52(1'b0), .w57(1'b0),
        .w62(1'b1), .w67(1'b1), .w72(1'b1), .w77(z_n[17]), .w82(z_n[16]), .w87(zp_n[2]),
        .w104(tar_n[16]), .w111(tar_n[17]), .w203(y_n[16]), .w218(y_n[17]), .w233(yp_n[2]),
        .w304(sar[16]), .w311(sar[17]), .w318(sp[2]));
    dg971 sheet_dg971 (
        .w2(1'b0), .w6(1'b0), .w10(1'b0), .w14(adp[1]), .w18(adbus[15]), .w22(adbus[14]),
        .w26(gate_tar), .w30(1'b1), .w34(1'b1), .w38(~gate_tar), .w42(set_tar), .w46(set_sar),
        .w50(1'b0), .w54(1'b0), .w58(1'b0), .w62(1'b0), .w66(z_n[15]), .w70(z_n[14]),
        .w74(zp_n[1]), .w104(tar_n[15]), .w118(tar_n[14]), .w203(y_n[15]), .w218(yp_n[1]),
        .w233(y_n[14]), .w304(sar[15]), .w311(sp[1]), .w325(sar[14]));
    // DH011 uses ascending IBM significance in descending Verilog indices.
    dh011 sheet_dh011 (
        .z_reg_n({z_n[11],z_n[12],z_n[13]}), .ccu_indata(3'b0),
        .adbus({adbus[11],adbus[12],adbus[13]}), .inbus(3'b0),
        .set_tar(set_tar), .set_sar(set_sar), .gate_ccu_n(1'b1),
        .gate_adbus_n(gate_tar), .gate_inbus_n(1'b1), .gate_tar_n(~gate_tar),
        .tar_n({tar_n[11],tar_n[12],tar_n[13]}), .y_bus_n({y_n[11],y_n[12],y_n[13]}),
        .sar({sar[11],sar[12],sar[13]}));
    dj011 sheet_dj011 (
        .w2(1'b0), .w7(1'b0), .w12(1'b0), .w17(adbus[10]), .w22(adbus[9]), .w27(adbus[8]),
        .w32(gate_tar), .w37(1'b1), .w42(1'b1), .w47(~gate_tar), .w52(set_tar), .w57(set_sar),
        .w62(1'b0), .w67(1'b0), .w72(1'b0), .w77(z_n[10]), .w82(z_n[9]), .w87(z_n[8]),
        .w104(tar_n[8]), .w111(tar_n[9]), .w118(tar_n[10]), .w203(y_n[8]), .w218(y_n[9]),
        .w233(y_n[10]), .w304(sar[8]), .w311(sar[9]), .w318(sar[10]));
    dl001 sheet_dl001 (
        .w2(1'b0), .w7(1'b0), .w12(1'b0), .w17(adbus[5]), .w22(adbus[4]), .w27(adbus[3]),
        .w32(gate_tar), .w37(1'b1), .w42(1'b1), .w47(~gate_tar), .w52(set_tar), .w57(set_sar),
        .w62(1'b0), .w67(1'b0), .w72(1'b0), .w77(z_n[5]), .w82(z_n[4]), .w87(z_n[3]),
        .w104(tar_n[3]), .w111(tar_n[4]), .w118(tar_n[5]), .w203(y_n[3]), .w218(y_n[4]),
        .w233(y_n[5]), .w304(sar[3]), .w311(sar[4]), .w318(sar[5]));
    dm001 sheet_dm001 (
        .w2(1'b0), .w7(1'b0), .w12(1'b0), .w17(adbus[2]), .w22(adbus[1]), .w27(adbus[0]),
        .w32(gate_tar), .w37(1'b1), .w42(1'b1), .w47(~gate_tar), .w52(set_tar), .w57(set_sar),
        .w62(1'b0), .w67(1'b0), .w72(1'b0), .w77(z_n[2]), .w82(z_n[1]), .w87(z_n[0]),
        .w104(tar_n[0]), .w111(tar_n[1]), .w118(tar_n[2]), .w203(y_n[0]), .w218(y_n[1]),
        .w233(y_n[2]), .w304(sar[0]), .w311(sar[1]), .w318(sar[2]));
    dk971 sheet_dk971 (
        .w2(1'b0), .w7(1'b0), .w12(1'b0), .w17(adp[0]), .w22(adbus[7]), .w27(adbus[6]),
        .w32(gate_tar), .w37(1'b1), .w42(1'b1), .w47(~gate_tar), .w52(set_tar), .w57(set_sar),
        .w62(1'b0), .w67(1'b0), .w72(1'b0), .w77(z_n[7]), .w82(z_n[6]), .w87(zp_n[0]),
        .w104(tar_n[6]), .w111(tar_n[7]), .w203(y_n[6]), .w218(y_n[7]), .w233(yp_n[0]),
        .w304(sar[6]), .w311(sar[7]), .w318(sp[0]));
endmodule
