// The simulation cycle source drives the adapter entry. Carry the
// physical ADBUS polarities through cables 4 and 5 to the Y gates.
module ald_address (
    input wire [17:0] entry,
    input wire [7:0] switches,
    input wire set_sar, reset, channel_ipl, por, not_init_n, reset_switch,
    input wire [2:0] grants,
    input wire [1:0] timing_n,
    output wire [17:0] adbus,
    output wire [17:11] high_sar,
    input wire [10:0] low_sar,
    input wire parity1,
    output wire [17:1] frame_address,
    output wire ad_parity1, request_ipl, reset_frame,
    output wire [2:0] bids,
    output wire [3:0] enabled,
    output wire [0:7] channel_switches
);
    wire [0:17] cable4, cable5, cable6;
    wire [17:0] sar = {high_sar,low_sar};
    wire [7:0] positions;
    wire parity_x, parity0;
    ab004 cable_four (.entry({positions, 2'b00, 4'b0100, 1'b0,
        ~^entry[17:16], entry[17:16]}), .routed(cable4));
    assign channel_switches = cable4[0:7];
    ab005 cable_five (.entry({~^entry[15:8], entry[15:8], ~^entry[7:0], entry[7:0]}),
        .routed(cable5));
    wire [0:14] controls;
    ab006 cable_six (.entry({controls,channel_ipl,2'b00}), .routed(cable6));

    aa002 interface34 (
        .w2(1'b0), .w4(1'b0), .w6(1'b0), .w8(1'b0),
        .w10(cable4[8]), .w12(cable4[9]), .w14(cable4[10]), .w16(cable4[11]),
        .w18(cable4[12]), .w20(cable4[13]), .w22(cable4[14]), .w24(cable4[15]),
        .w26(cable4[16]), .w28(cable4[17]), .w30(switches[7]), .w32(switches[6]),
        .w34(switches[5]), .w36(switches[4]), .w38(switches[3]), .w40(switches[2]),
        .w42(switches[1]), .w44(switches[0]), .w46(1'b0), .w48(1'b0),
        .w50(1'b0), .w52(1'b0), .w54(reset), .w56(1'b0),
        .w58(1'b0), .w60(1'b0), .w62(1'b0), .w64(1'b0),
        .w66(1'b0), .w68(1'b0), .w70(1'b0), .w72(1'b0),
        .w108(enabled[2]), .w110(enabled[1]), .w112(enabled[0]), .w114(bids[0]),
        .w125(positions[7]), .w127(positions[6]), .w129(positions[5]), .w131(positions[4]),
        .w133(positions[0]), .w148(bids[2]), .w150(bids[1]), .w152(enabled[3]),
        .w172(parity_x), .w174(adbus[17]), .w176(adbus[16]), .w179(positions[3]),
        .w181(positions[2]), .w183(positions[1]));
    aa003 interface56 (
        .w2(cable5[0]), .w4(cable5[1]), .w6(cable5[2]), .w8(cable5[3]),
        .w10(cable5[4]), .w12(cable5[5]), .w14(cable5[6]), .w16(cable5[7]),
        .w18(cable5[8]), .w20(cable5[9]), .w22(cable5[10]), .w24(cable5[11]),
        .w26(cable5[12]), .w28(cable5[13]), .w30(cable5[14]), .w32(cable5[15]),
        .w34(cable5[16]), .w36(cable5[17]), .w38(cable6[15]), .w40(cable6[16]),
        .w42(cable6[17]), .w44(timing_n[0]), .w46(timing_n[1]), .w48(grants[2]),
        .w50(grants[1]), .w52(grants[0]), .w54(1'b1), .w56(1'b1),
        .w58(1'b0), .w60(1'b1), .w62(1'b1), .w64(1'b0),
        .w66(1'b1), .w68(por), .w70(not_init_n), .w72(reset_switch),
        .w102(controls[11]), .w104(controls[12]), .w109(controls[14]), .w114(controls[13]),
        .w116(adbus[9]), .w118(adbus[8]), .w120(ad_parity1), .w122(adbus[7]),
        .w124(controls[7]), .w126(controls[8]), .w128(controls[9]), .w130(controls[10]),
        .w132(adbus[3]), .w134(adbus[2]), .w136(adbus[1]), .w138(adbus[0]),
        .w141(adbus[12]), .w143(adbus[11]), .w145(adbus[10]), .w147(request_ipl),
        .w155(parity0), .w157(adbus[15]), .w159(adbus[14]), .w161(adbus[13]),
        .w164(controls[4]), .w166(controls[5]), .w168(controls[6]), .w171(controls[0]),
        .w173(controls[1]), .w175(controls[2]), .w177(controls[3]), .w180(adbus[6]),
        .w182(adbus[5]), .w184(adbus[4]));

    df971 sar_x (.w2(parity_x), .w7(adbus[17]), .w12(adbus[16]), .w17(1'b0),
        .w22(1'b1), .w27(1'b1), .w32(1'b1), .w37(1'b0), .w42(set_sar),
        .w47(1'b0), .w52(1'b0), .w57(1'b0), .w62(1'b1), .w67(1'b1),
        .w72(1'b1), .w77(1'b1), .w82(1'b1), .w87(1'b1),
        .w311(high_sar[17]), .w304(high_sar[16]));
    dg971 sar_0 (.w2(1'b0), .w6(1'b0), .w10(1'b0), .w14(parity0),
        .w18(adbus[15]), .w22(adbus[14]), .w26(1'b0), .w30(1'b1),
        .w34(1'b1), .w38(1'b1), .w42(1'b0), .w46(set_sar), .w50(1'b0),
        .w54(1'b0), .w58(1'b0), .w62(1'b0), .w66(1'b1), .w70(1'b1), .w74(1'b1),
        .w304(high_sar[15]), .w325(high_sar[14]));
    dh011 sar_2 (.z_reg_n(3'b111), .ccu_indata(3'b000),
        .adbus({adbus[11],adbus[12],adbus[13]}), .inbus(3'b000),
        .set_tar(1'b0), .set_sar(set_sar), .gate_ccu_n(1'b1), .gate_adbus_n(1'b0),
        .gate_inbus_n(1'b1), .gate_tar_n(1'b1),
        .sar({high_sar[11],high_sar[12],high_sar[13]}));

    ald_frame_address pins (
        .sar(sar), .parity1(parity1), .reset(reset), .call(1'b0),
        .mem_reset(1'b0), .mem_store_new(1'b0), .bad_address(1'b0),
        .allow_diag_n(1'b1), .reset_diag(1'b0),
        .frame_address(frame_address), .reset_frame(reset_frame));
endmodule
