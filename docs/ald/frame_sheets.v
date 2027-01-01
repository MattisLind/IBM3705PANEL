// Passive connector wiring shared by the hybrid backplane and ALD CCU.
module ald_frame_address (
    input wire [17:0] sar,
    input wire parity1, reset, call, mem_reset, mem_store_new, bad_address,
    input wire allow_diag_n, reset_diag,
    output wire [17:1] frame_address,
    output wire sar1_ok, frame_call, frame_mem_reset, frame_store_new, reset_frame
);
    wire call_pin;
    // The FET memory interface carries a word address. SAR 1.7 is local.
    wire [17:1] frame;
    wire [0:17] memory_controls;
    ds001 address_drivers (
        .w2(call), .w6(sar[17]), .w10(sar[16]), .w14(sar[15]),
        .w18(sar[14]), .w22(sar[13]), .w26(sar[12]), .w30(sar[11]),
        .w34(sar[10]), .w38(sar[9]), .w42(sar[8]), .w46(parity1),
        .w50(sar[7]), .w54(sar[6]), .w58(sar[5]), .w62(sar[4]),
        .w66(sar[3]), .w70(sar[2]), .w74(sar[1]), .w78(sar[0]),
        .w279(sar1_ok), .w201(frame[14]), .w203(frame[13]), .w204(frame[12]), .w205(frame[11]),
        .w207(frame[10]), .w208(frame[9]), .w243(frame[17]), .w244(frame[8]),
        .w246(frame[7]), .w247(frame[6]), .w248(frame[5]), .w250(frame[4]),
        .w301(frame[3]), .w302(frame[2]), .w304(frame[1]), .w307(frame[16]),
        .w308(frame[15]), .w305(call_pin));
    db101 memory_pins (
        .w2(mem_reset), .w7(mem_store_new), .w12(reset_diag), .w17(allow_diag_n),
        .w22(bad_address), .w27(reset), .w32(1'b0), .w37(1'b0),
        .w42(1'b0), .w47(1'b0), .w52(1'b0), .w57(1'b0),
        .w62(1'b0), .w67(1'b0), .w72(1'b0), .w77(1'b0),
        .w82(1'b0), .w87(1'b1), .w201(memory_controls[0]), .w202(memory_controls[1]),
        .w204(memory_controls[2]), .w205(memory_controls[3]), .w206(memory_controls[4]), .w208(memory_controls[5]),
        .w243(memory_controls[12]), .w245(memory_controls[13]), .w246(memory_controls[14]), .w247(memory_controls[15]),
        .w249(memory_controls[16]), .w250(memory_controls[17]), .w301(memory_controls[6]), .w302(memory_controls[7]),
        .w304(memory_controls[8]), .w305(memory_controls[9]), .w307(memory_controls[10]), .w308(memory_controls[11]));
    am001 memory_cables (
        .w2(memory_controls[0]), .w4(memory_controls[1]), .w6(memory_controls[2]), .w8(memory_controls[3]),
        .w10(memory_controls[4]), .w12(memory_controls[5]), .w14(memory_controls[6]), .w16(memory_controls[7]),
        .w18(memory_controls[8]), .w20(memory_controls[9]), .w22(memory_controls[10]), .w24(memory_controls[11]),
        .w26(memory_controls[12]), .w28(memory_controls[13]), .w30(memory_controls[14]), .w32(memory_controls[15]),
        .w34(memory_controls[16]), .w36(memory_controls[17]), .w38(frame[17]), .w40(frame[8]),
        .w42(frame[7]), .w44(frame[6]), .w46(frame[5]), .w48(frame[4]),
        .w50(frame[3]), .w52(frame[2]), .w54(frame[1]), .w56(call_pin),
        .w58(frame[16]), .w60(frame[15]), .w62(frame[14]), .w64(frame[13]),
        .w66(frame[12]), .w68(frame[11]), .w70(frame[10]), .w72(frame[9]),
        .w102(frame_address[3]), .w104(frame_address[2]), .w106(frame_address[1]), .w125(frame_address[12]),
        .w127(frame_address[11]), .w129(frame_address[10]), .w132(frame_address[6]), .w134(frame_address[5]),
        .w136(frame_address[4]), .w146(frame_address[15]), .w148(frame_address[14]), .w150(frame_address[13]),
        .w153(frame_address[9]), .w155(frame_address[8]), .w157(frame_address[7]), .w161(frame_address[17]),
        .w165(frame_address[16]), .w171(reset_frame), .w163(frame_call), .w167(frame_mem_reset), .w169(frame_store_new));
endmodule

// Byte enables and external write parity are ordered {IBM byte 0, byte 1}.
// sense_p follows the hybrid wrapper's original [0] = IBM byte 0 order.
module ald_frame_data (
    input wire [15:0] memory_data, store_data,
    input wire [1:0] gate_sense_n, store_p_n, memory_parity,
    output wire [15:0] write_data, sense,
    output wire [1:0] write_parity, sense_p
);
    wire [15:0] drive_n, store_n, sense_n, cable_store_n, cable_sense_n;
    wire [1:0] parity, store_parity, cable_parity, connector_parity;
    assign write_data = ~cable_store_n;

    // Volume II p. 23, storage cables 32 and 33.
    am002 cables (
        .w2(connector_parity[0]), .w4(store_n[8]), .w6(store_n[9]),
        .w8(store_n[10]), .w10(store_n[11]), .w12(store_n[12]),
        .w14(store_n[13]), .w16(store_n[14]), .w18(store_n[15]),
        .w20(connector_parity[1]), .w22(store_n[0]), .w24(store_n[1]),
        .w26(store_n[2]), .w28(store_n[3]), .w30(store_n[4]),
        .w32(store_n[5]), .w34(store_n[6]), .w36(store_n[7]),
        .w38(memory_parity[1]), .w40(~memory_data[8]), .w42(~memory_data[9]),
        .w44(~memory_data[10]), .w46(~memory_data[11]), .w48(~memory_data[12]),
        .w50(~memory_data[13]), .w52(~memory_data[14]), .w54(~memory_data[15]),
        .w56(memory_parity[0]), .w58(~memory_data[0]), .w60(~memory_data[1]),
        .w62(~memory_data[2]), .w64(~memory_data[3]), .w66(~memory_data[4]),
        .w68(~memory_data[5]), .w70(~memory_data[6]), .w72(~memory_data[7]),
        .w101(cable_sense_n[15]), .w103(cable_sense_n[14]), .w105(cable_sense_n[13]),
        .w107(cable_sense_n[12]), .w110(cable_store_n[7]), .w112(cable_store_n[6]),
        .w114(cable_store_n[5]), .w116(cable_store_n[4]), .w119(cable_store_n[15]),
        .w121(cable_store_n[14]), .w123(cable_store_n[13]), .w125(cable_store_n[12]),
        .w127(cable_sense_n[7]), .w129(cable_sense_n[6]), .w131(cable_sense_n[5]),
        .w133(cable_sense_n[4]), .w136(cable_sense_n[11]), .w138(cable_sense_n[10]),
        .w140(cable_sense_n[9]), .w143(cable_store_n[11]), .w145(cable_store_n[10]),
        .w147(cable_store_n[9]), .w150(cable_sense_n[3]), .w152(cable_sense_n[2]),
        .w154(cable_sense_n[1]), .w156(cable_sense_n[8]), .w158(cable_parity[0]),
        .w163(cable_sense_n[0]), .w165(cable_parity[1]), .w171(cable_store_n[3]),
        .w173(cable_store_n[2]), .w175(cable_store_n[1]), .w177(cable_store_n[8]),
        .w184(cable_store_n[0]), .w179(write_parity[1]), .w186(write_parity[0]));

    // IBM byte 0
    ds003 sheet_ds003 (
        .w2(cable_sense_n[15]), .w7(cable_sense_n[14]), .w12(cable_sense_n[13]), .w17(cable_sense_n[12]),
        .w22(cable_sense_n[11]), .w27(cable_sense_n[10]), .w32(cable_sense_n[9]), .w37(cable_sense_n[8]),
        .w42(cable_parity[0]), .w47(drive_n[15]), .w52(drive_n[11]), .w57(drive_n[14]),
        .w62(drive_n[10]), .w67(drive_n[13]), .w72(drive_n[9]), .w77(drive_n[12]),
        .w82(drive_n[8]), .w87(store_parity[0]), .w114(connector_parity[0]), .w101(store_n[13]), .w102(store_n[14]),
        .w104(store_n[15]), .w105(parity[0]), .w107(sense_n[8]), .w108(sense_n[9]),
        .w115(store_n[8]), .w117(store_n[9]), .w118(store_n[10]), .w119(store_n[11]),
        .w121(store_n[12]), .w127(sense_n[10]), .w129(sense_n[11]), .w130(sense_n[12]),
        .w131(sense_n[13]), .w133(sense_n[14]), .w134(sense_n[15]));

    ds002 sheet_ds002 (
        .w2(gate_sense_n[1]), .w6(store_data[15]), .w10(store_data[14]), .w14(store_data[13]),
        .w18(store_data[12]), .w22(store_data[9]), .w26(store_data[8]), .w30(store_p_n[1]),
        .w34(store_data[11]), .w38(store_data[10]), .w42(parity[0]), .w46(sense_n[8]),
        .w50(sense_n[9]), .w54(sense_n[10]), .w58(sense_n[11]), .w62(sense_n[12]),
        .w66(sense_n[13]), .w70(sense_n[14]), .w74(sense_n[15]), .w103(drive_n[11]),
        .w110(store_parity[0]), .w117(drive_n[8]), .w124(drive_n[9]), .w131(drive_n[12]),
        .w138(drive_n[13]), .w145(drive_n[14]), .w152(drive_n[15]), .w159(sense[8]),
        .w166(sense[12]), .w173(sense_p[0]), .w180(sense[9]), .w187(sense[13]),
        .w203(sense[10]), .w209(sense[14]), .w215(sense[11]), .w221(sense[15]),
        .w227(drive_n[10]));

    // IBM byte 1
    ds005 sheet_ds005 (
        .w2(cable_sense_n[7]), .w7(cable_sense_n[6]), .w12(cable_sense_n[5]), .w17(cable_sense_n[4]),
        .w22(cable_sense_n[3]), .w27(cable_sense_n[2]), .w32(cable_sense_n[1]), .w37(cable_sense_n[0]),
        .w42(cable_parity[1]), .w47(drive_n[7]), .w52(drive_n[3]), .w57(drive_n[6]),
        .w62(drive_n[2]), .w67(drive_n[5]), .w72(drive_n[1]), .w77(drive_n[4]),
        .w82(drive_n[0]), .w87(store_parity[1]), .w114(connector_parity[1]), .w101(store_n[5]), .w102(store_n[6]),
        .w104(store_n[7]), .w105(parity[1]), .w107(sense_n[0]), .w108(sense_n[1]),
        .w115(store_n[0]), .w117(store_n[1]), .w118(store_n[2]), .w119(store_n[3]),
        .w121(store_n[4]), .w127(sense_n[2]), .w129(sense_n[3]), .w130(sense_n[4]),
        .w131(sense_n[5]), .w133(sense_n[6]), .w134(sense_n[7]));

    ds004 sheet_ds004 (
        .w2(gate_sense_n[0]), .w6(store_data[7]), .w10(store_data[6]), .w14(store_data[5]),
        .w18(store_data[4]), .w22(store_data[1]), .w26(store_data[0]), .w30(store_p_n[0]),
        .w34(store_data[3]), .w38(store_data[2]), .w42(parity[1]), .w46(sense_n[0]),
        .w50(sense_n[1]), .w54(sense_n[2]), .w58(sense_n[3]), .w62(sense_n[4]),
        .w66(sense_n[5]), .w70(sense_n[6]), .w74(sense_n[7]), .w103(drive_n[3]),
        .w110(store_parity[1]), .w117(drive_n[0]), .w124(drive_n[1]), .w131(drive_n[4]),
        .w138(drive_n[5]), .w145(drive_n[6]), .w152(drive_n[7]), .w159(sense[0]),
        .w166(sense[4]), .w173(sense_p[1]), .w180(sense[1]), .w187(sense[5]),
        .w203(sense[2]), .w209(sense[6]), .w215(sense[3]), .w221(sense[7]),
        .w227(drive_n[2]));
endmodule
