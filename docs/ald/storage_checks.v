// Phase-level check paths, Vol II pp. 63, 66–67, 75, 105–106, 115.
// Only the paths used in continuous level-1 execution are wired.
module ald_storage_checks (
    input wire osc, reset, inhibit_sdr, a_time, bx_n, any_i_n, inhibit_b, io_inhibit_n,
    input wire [3:0] phase,
    input wire [17:0] sar,
    input wire sar_xp, sar0_p, sar1_ok,
    input wire [1:0] op_ok, sdr_ok,
    input wire [2:0] alu_error, b_check_pins,
    input wire out79_n, check_reset, start_cd_n,
    input wire [7:0] z,
    output wire machine_check, hard_stop_n, hard_stop, check_ipl, test_mode_n
);
    wire sar_x_ok, sar0_ok;
    // Storage protection key I/O inactive.
    cv001 sheet_cv001 (
        .w2(~a_time), .w6(sar_xp), .w10(1'b0), .w14(1'b1),
        .w18(sar[17]), .w22(sar[16]), .w26(sar0_p), .w30(sar[15]), .w34(sar[14]),
        .w38(1'b1), .w42(1'b1), .w46(sar[13]), .w50(sar[12]), .w54(sar[11]),
        .w58(1'b1), .w62(1'b1), .w66(1'b1), .w70(sar[10]), .w74(sar[9]), .w78(sar[8]),
        .w82(1'b1), .w86(1'b1), .w90(1'b1), .w445(sar0_ok), .w457(sar_x_ok));

    wire [2:0] result_error;
    wire [9:0] sampled_ok;
    wire [9:0] ok;
    ck003 sheet_ck003 (
        .w2(1'b0), .w5(reset), .w8(inhibit_b), .w11(bx_n),
        .w14(~a_time), .w17(~phase[3]), .w20(~phase[1]), .w23(~phase[2]),
        .w26(~phase[0]), .w29(any_i_n), .w32(1'b0), .w35(1'b1), .w38(inhibit_sdr),
        .w41(io_inhibit_n), .w44(sar0_ok), .w47(sar_x_ok),
        .w50(b_check_pins[2]), .w53(result_error[2]), .w56(b_check_pins[1]),
        .w59(result_error[1]), .w62(b_check_pins[0]), .w65(result_error[0]),
        .w68(op_ok[1]), .w71(sdr_ok[1]), .w74(op_ok[0]), .w77(sdr_ok[0]), .w80(sar1_ok),
        .w153(ok[6]), .w161(ok[5]), .w177(ok[2]), .w185(ok[1]), .w253(ok[0]),
        .w261(ok[4]), .w269(ok[3]), .w306(ok[7]), .w341(ok[9]), .w353(ok[8]));

    ald_check_sampler samples (
        .osc(osc), .reset(reset), .t3(phase[0]), .a_time(a_time),
        .alu_error(alu_error), .ok(ok), .result_error(result_error),
        .sampled_ok(sampled_ok));

    // CK007 receives the same settled CK003 events as CK006. W35,
    // W38 and W41 use the complementary positive ALU/B outputs.
    // Other exception sources and the external scanner are inactive.
    wire check_n, request_n, program_check_n, clear_check;
    ck007 sheet_ck007 (
        .w2(1'b1), .w5(1'b1), .w8(1'b1), .w11(1'b1),
        .w14(sampled_ok[0]), .w17(sampled_ok[1]), .w20(sampled_ok[3]),
        .w23(sampled_ok[5]), .w26(sampled_ok[2]), .w29(sampled_ok[4]),
        .w32(sampled_ok[6]), .w35(~sampled_ok[7]), .w38(~sampled_ok[8]),
        .w41(~sampled_ok[9]), .w44(1'b0), .w47(1'b1), .w50(1'b0),
        .w53(1'b1), .w56(1'b1), .w59(1'b1), .w62(1'b1), .w65(1'b1),
        .w68(1'b1), .w71(1'b0), .w304(program_check_n), .w404(request_n));

    // Standalone fixture starts in the not-initialized check-stop mode.
    // The operator panel is active, in process, with scan and IPL disabled.
    wire stop_mode, bypass;
    cu005 sheet_cu005 (
        .w2(out79_n), .w11(1'b0), .w20(1'b1), .w29(reset), .w38(reset),
        .w47(~z[7]), .w56(~z[5]), .w65(~z[4]), .w74(~z[3]), .w83(~z[2]),
        .w104(test_mode_n), .w118(stop_mode), .w213(bypass));
    cu006 sheet_cu006 (
        .w2(1'b1), .w5(1'b1), .w8(1'b0), .w11(check_reset), .w14(1'b1),
        .w17(bx_n), .w20(~phase[3]), .w23(check_n), .w26(request_n),
        .w29(1'b1), .w32(1'b1), .w35(out79_n), .w38(1'b0), .w41(1'b1),
        .w44(1'b0), .w47(start_cd_n), .w50(stop_mode), .w53(bypass),
        .w56(1'b0), .w59(1'b0), .w62(1'b1), .w65(1'b0), .w68(1'b1),
        .w71(1'b0), .w74(~reset), .w77(1'b0), .w80(reset),
        .w83(1'b1), .w86(~z[6]), .w159(clear_check), .w203(hard_stop_n),
        .w239(check_ipl), .w331(hard_stop));
    ck006 sheet_ck006 (
        .w2(1'b1), .w7(1'b1), .w12(sampled_ok[0]), .w17(sampled_ok[1]),
        .w22(sampled_ok[3]), .w27(sampled_ok[5]), .w32(sampled_ok[2]),
        .w37(sampled_ok[4]), .w42(sampled_ok[6]), .w47(sampled_ok[7]),
        .w52(sampled_ok[8]), .w57(sampled_ok[9]), .w62(program_check_n), .w67(1'b1),
        .w72(clear_check), .w77(1'b1), .w82(1'b1), .w87(1'b1), .w203(check_n));
    assign machine_check = ~check_n;
endmodule

// Simulation-only state boundary in the execution wiring inventory.
module ald_check_sampler (
    input wire osc, reset, t3, a_time,
    input wire [2:0] alu_error,
    input wire [9:0] ok,
    output reg [2:0] result_error,
    output reg [9:0] sampled_ok
);
    // Sample the settled result entering T0 before the next operands
    // replace A/B. The first reset-seeded A has no preceding result.
    reg running;
    always @(osc) begin
        if (reset) begin
            running <= 0;
            result_error <= 0;
        end else if (t3 && (running || a_time)) begin
            running <= 1;
            result_error <= alu_error;
        end
    end
    // Sample at the end of each phase to exclude delta-cycle hazards.
    // The test fixture starts with uninitialized SDR until the first B.
    always @(osc)
        sampled_ok <= reset || !running ? 10'h3ff : ok;
endmodule
