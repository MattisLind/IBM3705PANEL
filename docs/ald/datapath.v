// Simulation-only Volume III datapath. Controls are driven by a testbench
// until the C sheets supply them. All external data vectors are positive.
// Byte controls [2:0] are X, 0, 1. Group carries [0:6] are DF through DM.
module ald_datapath (
    input wire bad_address,
    input wire [7:0] force_b,
    input wire force_a_error, force_z_error,
    input wire [4:0] ls_address,
    input wire write_ls_n, gate_y, set_lar, gate_lar,
    input wire [17:0] adbus,
    input wire gate_tar, set_tar, set_sar,
    input wire [15:0] sense, force_a,
    input wire [2:0] force_ap,
    input wire complement_ap1_n, block_sdr,
    input wire [2:0] set_sdr,
    input wire [1:0] sense_parity, gate_z, sdr_parity_to_a,
    input wire set_op, set_ab, gate_sar, complement_a, shift_right,
    input wire [6:0] gate_sdr,
    input wire shift_0, shift_1, force_one, force_two,
    input wire [2:0] alu_and, alu_or, alu_add, set_z,
    input wire carry_in, exclusive_or_all, cross_lo_hi, cross_hi_lo,
    output wire [17:0] a, b, z, y, sar, tar, lar, sdr,
    output wire [15:0] op,
    output wire sdr_x7_n,
    output wire [1:0] z_byte_p_n,
    output wire [2:0] sp, sdr_p, zero, carry_hold, check_error, b_parity,
    output wire [1:0] op_ok,
    output wire [2:0] b_check_pins,
    output wire [6:0] carry
);
    wire [17:0] a_n, b_n, b0, b1, z_n, y_n, tar_n, sdr_n;
    wire [15:0] op_n;
    wire [2:0] ap, bp_n, zp_n, yp_n, zero_n;
    wire [6:0] tie_up, set_b;
    assign b = ~b_n;
    assign b_parity = ~bp_n;
    assign z = ~z_n;
    assign zero = ~zero_n;
    assign y = ~y_n;
    assign tar = ~tar_n;
    assign sdr_x7_n = sdr_n[16];
    assign sdr = ~sdr_n;
    assign op = ~op_n;

    ald_local_store registers (
        .force_b(force_b),
        .ls_address(ls_address), .write_ls_n(write_ls_n), .gate_y(gate_y),
        .set_lar(set_lar), .gate_lar(gate_lar), .set_b(set_b),
        .z_n(z_n), .y_n(y_n), .sar(sar), .z_parity_n(zp_n), .y_parity_n(yp_n),
        .b_n(b_n), .b0(b0), .b1(b1), .lar(lar), .b_parity_n(bp_n), .tie_up(tie_up));

    ald_transfer transfers (
        .adbus(adbus), .z_n(z_n), .zp_n(zp_n), .gate_tar(gate_tar), .set_tar(set_tar),
        .set_sar(set_sar), .tar_n(tar_n), .y_n(y_n), .sar(sar), .yp_n(yp_n), .sp(sp));

    ald_operands operands (
        .bad_address(bad_address), .op_ok(op_ok),
        .force_ap(force_ap), .complement_ap1_n(complement_ap1_n), .block_sdr(block_sdr),
        .sense_parity(sense_parity), .sdr_p(sdr_p),
        .z_n(z_n), .sar(sar), .sense(sense), .force_a(force_a), .zp_n({zp_n[2],z_byte_p_n}), .sp(sp),
        .set_sdr(set_sdr), .gate_z(gate_z), .sdr_parity_to_a(sdr_parity_to_a),
        .set_op(set_op), .set_ab(set_ab),
        .gate_sar(gate_sar), .complement_a(complement_a), .shift_right(shift_right),
        .gate_sdr(gate_sdr), .shift_0(shift_0), .shift_1(shift_1),
        .force_one(force_one), .force_two(force_two), .sdr_n(sdr_n),
        .a(a), .a_n(a_n), .op_n(op_n), .set_b(set_b), .ap(ap));

    ald_alu arithmetic (
        .z_byte_p_n(z_byte_p_n),
        .force_a_error(force_a_error), .force_z_error(force_z_error),
        .b_check_pins(b_check_pins),
        .a(a), .a_n(a_n), .b_n(b_n), .b0(b0), .b1(b1), .ap(ap), .bp_n(bp_n),
        .alu_and(alu_and), .alu_or(alu_or), .alu_add(alu_add), .set_z(set_z),
        .tie_up(tie_up), .carry_in(carry_in), .exclusive_or_all(exclusive_or_all),
        .cross_lo_hi(cross_lo_hi), .cross_hi_lo(cross_hi_lo), .gate_tar(gate_tar),
        .z_n(z_n), .zp_n(zp_n), .zero_n(zero_n), .carry_hold(carry_hold),
        .check_error(check_error), .carry(carry));
endmodule
