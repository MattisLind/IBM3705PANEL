// Level one panel and bootstrap cycle-steal path. MLM 6-961, 6-964.
module ald_load #(parameter ROM_FILE="build/ros.hex") (
    input wire out77_n, out79_n, z0_n, z2_n,
    input wire power_reset, test_reset, load_button, sample_a, sample_b,
    input wire c_n, t0_n, t1_n, t2_n, xb_n, da_n, bx_n, t01_n, boundary_n,
    input wire any_i, hard_stop_n, check_ipl, cs1_n, steal_n, last_i_n,
    input wire i1_xa_n, i1_b_n, i1_d_n, i1_xc_n, cd_n,
    input wire gate_indata_n,
    input wire [17:0] sar,
    output wire [7:0] ros_byte,
    output wire reset, bootstrap, loaded, ipl1, ipl2, countdown_n,
    output wire preempt, allow_instruction, go_maint, steal_cd_n, virgin_n,
    output wire virgin_cd_n, level1_next_n, level1_current_n, gate_irq_n, irq_addr4
);
    wire [2:0] bids=3'b0;
    wire [2:0] grants;
    wire [7:0] switches;
    wire [3:0] enabled=4'b0001;
    wire reset_button=0, request_ipl=0, tie_up=1, scan=0;
    wire start_reset=0, key_reset=reset|bootstrap, tests_n=1, stop_n=1;
    wire bid, store_steal, start_cd_n, start_n, go_n, store_ab;
    wire reset_switch, not_init_n, por_out;
    wire bid_maint;
    wire started_n, ipl1_n, bootstrap_n;
    wire load_in, load_out, reset_in, por, panel_n, status_b_n;
    wire phase_a, phase_b, phase_a_n, phase_b_n, panel_disable;
    wire diag_n, process_mode, status_n, tar_op_n;
    wire clk_step_n, single_test_n, scan_n, single_scan_n, pattern_n, check_stop_n, bypass_n;
    wire step, compare_stop, compare_irq, reg_n, storage_n;
    wire start_in, start_out, stop_in, display_in, display_out, store_in, store_out, check_in;
    wire power_off, ac_a, ac_b, lamp_test, compare_store, not_process;
    wire chan1, chan2, panel_check, active_reset, reset_switch_n, not_initialized;
    wire power_ipl_reset, phase1, phase23, phase3;
    ap003 diagnostic (.contact(12'h010), .w439(diag_n), .w402(single_test_n),
        .w411(scan_n), .w416(single_scan_n), .w425(pattern_n), .w432(clk_step_n),
        .w446(check_stop_n), .w453(bypass_n));
    ap004 mode (.contact(7'h08), .w425(process_mode),
        .w411(step), .w418(compare_stop), .w432(compare_irq));
    ap005 function_select (.contact(14'h400), .w2(1'b1), .w488(tar_op_n), .w567(status_n),
        .w553(storage_n), .w581(reg_n));
    ap006 keys (.reset(reset_button), .start(1'b0), .stop(1'b0),
        .store(1'b0), .display(1'b0), .check_reset(1'b0), .w425(reset_in),
        .w411(check_in), .w481(start_in), .w474(start_out), .w467(stop_in),
        .w453(display_in), .w446(display_out), .w439(store_in), .w432(store_out));
    ap007 channels (.load(load_button), .interrupt(1'b0), .ch1_a(1'b1),
        .ch1_b(1'b0), .ch2_a(1'b0), .ch2_b(1'b0), .w453(switches[7]), .w446(switches[6]),
        .w439(switches[5]), .w432(switches[4]), .w425(switches[3]), .w418(switches[2]),
        .w411(switches[1]), .w404(switches[0]), .w460(load_out), .w467(load_in));
    ap008 power (.w2(1'b0), .w12(1'b0), .w22(power_reset), .w32(1'b0),
        .w42(sample_a), .w52(sample_b), .w62(sample_b), .w72(sample_a),
        .compare_store(1'b0), .ce(1'b0), .lamp_test(1'b0),
        .w311(power_off), .w246(ac_a), .w239(ac_b), .w474(lamp_test),
        .w460(compare_store), .w304(panel_disable), .w317(por), .w325(phase_b), .w332(phase_a));
    // Diagnostic process position, status display, no machine check.
    cu001 panel (.w2(enabled[3]), .w9(enabled[2]), .w16(enabled[1]), .w23(enabled[0]), .w30(diag_n),
        .w37(process_mode), .w44(status_n), .w51(tar_op_n), .w58(phase_a), .w65(phase_b),
        .w72(por), .w79(panel_disable), .w86(1'b1), .w116(phase_b_n),
        .w125(phase_a_n), .w159(panel_n), .w281(status_b_n),
        .w170(not_process), .w230(chan1), .w314(chan2), .w251(panel_check));

    cp001 priority_control (.w2(bids[2]), .w8(bids[1]), .w14(bids[0]),
        .w20(xb_n), .w26(c_n), .w32(t0_n), .w38(t2_n), .w44(boundary_n),
        .w50(hard_stop_n), .w56(scan), .w62(bid_maint), .w68(loaded),
        .w74(ipl1), .w80(reset), .w510(allow_instruction), .w570(go_maint),
        .w582(preempt), .w564(grants[2]), .w554(grants[1]), .w547(grants[0]));
    cp007 timer (.w2(1'b1), .w11(t0_n), .w20(t2_n), .w29(1'b1),
        .w38(1'b0), .w47(1'b0), .w56(test_reset), .w65(phase_a_n),
        .w74(phase_b_n), .w83(ipl1_n), .w438(started_n), .w515(countdown_n));
    // No channel request, normal ROS or panel input 7E (adapter supplies it).
    cu010 control (.w2(request_ipl), .w5(reset_in), .w8(load_in), .w11(load_out),
        .w14(por), .w17(power_off), .w20(c_n), .w23(t0_n), .w26(t2_n),
        .w29(t1_n), .w32(any_i), .w35(started_n), .w38(countdown_n),
        .w41(out77_n), .w44(out79_n), .w47(1'b1), .w50(panel_n), .w53(status_b_n),
        .w56(tie_up), .w59(check_ipl), .w62(loaded), .w65(1'b0), .w68(z0_n), .w71(z2_n),
        .w142(reset_switch), .w568(not_init_n), .w221(por_out),
        .w126(active_reset), .w141(reset_switch_n), .w570(not_initialized),
        .w561(power_ipl_reset), .w552(phase1), .w589(phase23), .w575(phase3),
        .w407(ipl2), .w421(reset), .w512(ipl1_n), .w514(ipl1),
        .w582(bootstrap), .w583(bootstrap_n));

    cu003 buttons (.w2(reg_n), .w6(storage_n), .w10(start_in), .w14(start_out),
        .w18(display_in), .w22(display_out), .w26(store_in), .w30(store_out),
        .w34(xb_n), .w38(bx_n), .w42(cs1_n), .w46(t01_n), .w50(steal_n),
        .w54(boundary_n), .w58(go_maint), .w62(virgin_n), .w66(1'b1), .w70(panel_n),
        .w74(stop_n), .w78(start_reset), .w82(tests_n), .w86(key_reset),
        .w131(steal_cd_n), .w181(virgin_cd_n), .w214(go_n), .w411(start_n), .w512(start_cd_n), .w523(bid),
        .w537(store_ab), .w553(store_steal));

    cu007 maintenance (.w2(clk_step_n), .w6(pattern_n), .w10(single_scan_n),
        .w14(scan_n), .w18(single_test_n), .w22(xb_n), .w26(da_n),
        .w30(1'b1), .w34(1'b0), .w38(cs1_n), .w42(t0_n), .w46(1'b0),
        .w50(panel_n), .w54(go_n), .w58(start_n), .w62(store_ab), .w66(bid),
        .w70(store_steal), .w74(hard_stop_n), .w78(reset), .w82(bootstrap),
        .w417(bid_maint));

    // IPL level 1 bid. Other bids and interrupt sources inactive.
    wire entered, bid1, exit_n;
    cp005 bids_all (
        .w2(1'b0), .w5(1'b0), .w8(1'b0), .w11(1'b1), .w14(1'b0),
        .w17(1'b0), .w20(1'b0), .w23(1'b0), .w26(1'b1), .w29(1'b1),
        .w32(ipl2), .w35(1'b1), .w38(1'b0), .w41(1'b0), .w44(1'b0),
        .w47(1'b0), .w50(1'b0), .w53(1'b0), .w56(1'b0), .w59(1'b0),
        .w62(1'b0), .w65(1'b0), .w68(1'b0), .w71(1'b0), .w74(1'b0), .w211(bid1));
    cp002 levels (
        .w2(cd_n), .w5(i1_xa_n), .w8(t0_n), .w11(~any_i), .w14(last_i_n),
        .w17(1'b0), .w20(1'b0), .w23(virgin_n), .w26(entered), .w29(1'b0),
        .w32(1'b0), .w35(1'b0), .w38(bid1), .w41(1'b1), .w44(1'b1), .w47(1'b0),
        .w50(1'b1), .w53(1'b1), .w56(1'b1), .w59(1'b1), .w62(reset), .w65(1'b1),
        .w68(1'b1), .w71(1'b1), .w74(1'b1), .w77(1'b1),
        .w160(gate_irq_n), .w180(exit_n), .w374(level1_next_n), .w474(irq_addr4));
    cp003 current (
        .w2(cd_n), .w8(i1_b_n), .w14(i1_d_n), .w20(i1_xc_n), .w26(t0_n),
        .w32(last_i_n), .w38(1'b0), .w44(level1_next_n), .w50(1'b1), .w56(1'b1),
        .w62(1'b1), .w68(exit_n), .w74(virgin_cd_n), .w80(reset),
        .w204(entered), .w303(virgin_n), .w416(level1_current_n));
    wire ros2_n;
    cu009 select_ros (.w2(1'b1), .w12(panel_n), .w22(bootstrap_n), .w205(ros2_n));

    wire [7:0] alternate_data;
    // CW001 model is word-indexed. Physical SAR advances one byte per CS1.
    cw001 #(.ROM_FILE(ROM_FILE)) alternate (
        .w2(gate_indata_n), .w9(ros2_n), .w16(sar[10]), .w23(sar[9]),
        .w30(sar[0]), .w37(sar[8]), .w44(sar[7]), .w51(sar[6]),
        .w58(sar[5]), .w65(sar[4]), .w72(sar[3]), .w79(sar[2]), .w86(sar[1]),
        .w160(loaded), .w460(alternate_data[7]), .w452(alternate_data[6]), .w444(alternate_data[5]),
        .w436(alternate_data[4]), .w428(alternate_data[3]), .w420(alternate_data[2]),
        .w412(alternate_data[1]), .w404(alternate_data[0]));
    // Only the alternate ROS drives the CCU input DOTs in this configuration.
    cu012 indata (
        .w2(1'b0), .w3(1'b0), .w4(1'b0), .w5(1'b0),
        .w6(1'b0), .w7(1'b0), .w8(1'b0), .w9(1'b0),
        .w10(1'b0), .w12(1'b0), .w13(1'b0), .w14(1'b0),
        .w15(1'b0), .w16(1'b0), .w17(1'b0), .w18(1'b0),
        .w19(1'b0), .w20(1'b0), .w22(1'b0), .w23(1'b0),
        .w24(1'b0), .w25(1'b0), .w26(1'b0), .w27(1'b0),
        .w28(1'b0), .w29(1'b0), .w30(1'b0), .w32(1'b0),
        .w33(1'b0), .w34(1'b0), .w35(1'b0), .w36(1'b0),
        .w37(1'b0), .w38(1'b0), .w39(1'b0), .w40(1'b0),
        .w42(1'b0), .w43(1'b0), .w44(1'b0), .w45(1'b0),
        .w46(1'b0), .w47(1'b0), .w48(1'b0), .w49(1'b0),
        .w50(1'b0), .w52(1'b0), .w53(1'b0), .w54(1'b0),
        .w55(1'b0), .w56(1'b0), .w57(1'b0), .w58(alternate_data[7]),
        .w59(alternate_data[6]), .w60(alternate_data[5]), .w62(alternate_data[4]), .w63(alternate_data[3]),
        .w64(alternate_data[2]), .w65(alternate_data[1]), .w66(alternate_data[0]), .w67(1'b0),
        .w68(1'b0), .w69(1'b0), .w70(1'b0), .w72(1'b0),
        .w73(1'b0), .w74(1'b0), .w75(1'b0), .w76(1'b0),
        .w77(1'b0), .w78(1'b0), .w79(1'b0), .w80(1'b0),
        .w82(1'b0), .w83(1'b0), .w84(1'b0), .w85(1'b0),
        .w86(1'b0), .w87(1'b0), .w88(1'b0), .w89(1'b0),
        .w90(1'b0), .w92(1'b0), .w118(ros_byte[7]), .w104(ros_byte[6]),
        .w220(ros_byte[5]), .w204(ros_byte[4]), .w182(ros_byte[3]), .w166(ros_byte[2]),
        .w148(ros_byte[1]), .w133(ros_byte[0]));

endmodule
