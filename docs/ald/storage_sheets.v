// Volume III storage interface. The memory model supplies positive words.
// DS003/005 face the active-low connector. The cycle source supplies the
// store data and OP strobe. The inactive Z path contributes zero to M.
module ald_storage (
    input wire [15:0] store_data, memory_data,
    input wire set_op,
    output wire [15:0] write_data, sense, op
);
    wire [15:0] op_n;
    wire [1:0] m4, m5, m6, gate_z, parity_n;
    assign op = ~op_n;
    ald_frame_data pins (
        .memory_parity({~^memory_data[15:8], ~^memory_data[7:0]}),
        .memory_data(memory_data), .gate_sense_n(2'b00), .store_data(store_data),
        .store_p_n({^store_data[15:8], ^store_data[7:0]}),
        .write_data(write_data), .sense(sense), .sense_p(parity_n));

    dn001 sheet_dn001 (
        .w2(1'b1), .w12(1'b0), .w22(set_op), .w32(1'b1),
        .w42(1'b1), .w52(1'b1), .w62(sense[15]), .w72(sense[14]),
        .w82(sense[13]), .w304(op_n[13]), .w313(op_n[14]), .w343(op_n[15]));

    dn002 sheet_dn002 (
        .w2(1'b1), .w9(1'b1), .w16(1'b0), .w23(1'b0),
        .w30(set_op), .w37(1'b1), .w44(1'b1), .w51(1'b1),
        .w58(1'b1), .w65(1'b1), .w72(sense[11]), .w79(sense[12]),
        .w203(m4[0]), .w325(op_n[12]), .w348(op_n[11]));

    dp991 sheet_dp991 (
        .w2(1'b1), .w12(1'b0), .w22(1'b0), .w32(set_op),
        .w42(1'b1), .w52(1'b1), .w62(1'b1), .w72(sense[10]),
        .w82(sense[9]), .w111(gate_z[0]), .w203(m6[0]), .w217(m5[0]),
        .w326(op_n[9]), .w333(op_n[10]));

    dp992 sheet_dp992 (
        .w2(1'b1), .w5(1'b0), .w8(1'b0), .w11(1'b1),
        .w14(1'b0), .w17(1'b0), .w20(set_op), .w23(1'b1),
        .w26(1'b1), .w29(op_n[15]), .w32(op_n[14]), .w35(op_n[13]),
        .w38(m4[0]), .w41(op_n[12]), .w44(op_n[11]), .w47(m5[0]),
        .w50(m6[0]), .w53(gate_z[0]), .w56(op_n[10]), .w59(op_n[9]),
        .w62(1'b1), .w65(1'b1), .w68(parity_n[0]), .w71(sense[8]),
        .w326(op_n[8]));

    dq001 sheet_dq001 (
        .w2(1'b1), .w11(1'b0), .w20(set_op), .w29(1'b1),
        .w38(1'b1), .w47(1'b1), .w56(1'b1), .w65(sense[7]),
        .w74(sense[6]), .w83(sense[5]), .w304(op_n[5]), .w313(op_n[6]),
        .w343(op_n[7]));

    dq002 sheet_dq002 (
        .w2(1'b1), .w8(1'b1), .w14(1'b0), .w20(1'b0),
        .w26(set_op), .w32(1'b1), .w38(1'b1), .w44(1'b1),
        .w50(1'b1), .w56(1'b1), .w62(1'b1), .w68(1'b1),
        .w74(1'b1), .w80(sense[3]), .w86(sense[4]), .w203(m4[1]),
        .w325(op_n[4]), .w348(op_n[3]));

    dr991 sheet_dr991 (
        .w2(1'b1), .w12(1'b0), .w22(1'b0), .w32(set_op),
        .w42(1'b1), .w52(1'b1), .w62(1'b1), .w72(sense[2]),
        .w82(sense[1]), .w111(gate_z[1]), .w203(m6[1]), .w217(m5[1]),
        .w326(op_n[1]), .w333(op_n[2]));

    dr992 sheet_dr992 (
        .w2(1'b1), .w5(1'b0), .w8(1'b0), .w11(1'b1),
        .w14(1'b0), .w17(1'b0), .w20(set_op), .w23(1'b1),
        .w26(1'b1), .w29(1'b1), .w32(1'b1), .w35(op_n[7]),
        .w38(op_n[6]), .w41(op_n[5]), .w44(m4[1]), .w47(op_n[4]),
        .w50(op_n[3]), .w53(m5[1]), .w56(m6[1]), .w59(gate_z[1]),
        .w62(op_n[2]), .w65(op_n[1]), .w68(parity_n[1]), .w71(sense[0]),
        .w326(op_n[0]));
endmodule
