// IPL wiring, Volume II pp. 29-31, 44-51, 82, 102, 108-109,
// IIa p. 5 and III pp. 38, 47, 52 and 62.
// The cycle sequencer supplies ADBUS, SET SAR and GATE CCU INDATA.
module ald_backplane #(parameter ROM_FILE = "build/ros.hex") (
    input wire osc_8mhz, power_reset, test_reset, load_button, reset_button,
    input wire sample_a, sample_b, set_sar, gate_indata_n,
    input wire [17:0] adapter_address,
    input wire channel_ipl,
    output wire [17:1] frame_address,
    output wire reset_frame,
    input wire [15:0] store_data, memory_data,
    input wire set_op,
    output wire [15:0] write_data, sense, op,
    output wire [17:0] sar,
    output wire [7:0] ros_byte,
    output wire load_lamp, panel_lamp, hard_stop_lamp, test_lamp, wait_lamp,
    output wire [0:3] display_b,
    output wire branch, exit_op, balr,
    output wire reset, ipl1, ipl2, bootstrap, loaded, countdown_n,
    output wire t0_n, t2_n, i1
);
    wire load_in, load_out, reset_in, por, panel_n, status_b_n;
    wire phase_a, phase_b, phase_a_n, phase_b_n, panel_disable;
    wire diag_n, process_mode, status_n, tar_op_n;
    wire clk_step_n, single_test_n, scan_n, single_scan_n, pattern_n, check_stop_n, bypass_n;
    wire step, compare_stop, compare_irq, reg_n, storage_n;
    wire start_in, start_out, stop_in, display_in, display_out, store_in, store_out, check_in;
    wire power_off, ac_a, ac_b, lamp_test, compare_store, not_process;
    wire chan1, chan2, panel_check, active_reset, reset_switch_n, not_initialized;
    wire power_ipl_reset, phase1, phase23, phase3, tie_up, check_ipl;
    wire xb_n, bx_n, da_n, cs1_c_n, cs2_c, cs1_n, t01_n, steal_n, boundary_n;
    wire i1_xb_n, i1_cd_n, i23_n, wait_ind, i1_n;
    wire stop_n, hard_stop_n, hard_stop, panel_store_n, clock_step;
    wire [17:0] adbus;
    wire [7:0] switches;
    wire [2:0] bids, grants;
    wire [3:0] enabled;
    wire [1:0] cable_timing_n;
    wire ad_parity1, parity1, request_ipl, reset_switch, not_init_n, por_out;
    ald_address address (.entry(adapter_address), .switches(switches), .set_sar(set_sar),
        .reset(reset), .channel_ipl(channel_ipl), .por(por_out), .not_init_n(not_init_n),
        .reset_switch(reset_switch), .grants(grants), .timing_n(cable_timing_n),
        .adbus(adbus), .high_sar(sar[17:11]), .low_sar(sar[10:0]), .parity1(parity1),
        .frame_address(frame_address), .request_ipl(request_ipl), .reset_frame(reset_frame),
        .ad_parity1(ad_parity1), .bids(bids), .enabled(enabled));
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

    wire c_n, t1_n, any_i, started_n, ipl1_n, bootstrap_n;
    wire preempt, allow_instruction, go_maint, scan, bid_maint;
    cp001 priority_control (.w2(bids[2]), .w8(bids[1]), .w14(bids[0]),
        .w20(xb_n), .w26(c_n), .w32(t0_n), .w38(t2_n), .w44(boundary_n),
        .w50(hard_stop_n), .w56(scan), .w62(bid_maint), .w68(loaded),
        .w74(ipl1), .w80(reset), .w510(allow_instruction), .w570(go_maint),
        .w582(preempt), .w564(grants[2]), .w554(grants[1]), .w547(grants[0]));
    cc_timing_sheets #(.RING_SEED(1'b0)) timing (
        .osc_8mhz(osc_8mhz), .fet_memory(1'b1), .gate_display_a_n(1'b1),
        .load_store_n(1'b1), .panel_store_n(panel_store_n), .reset(reset),
        .ls_select_1357_n(1'b1), .ls_select_2367_n(1'b1), .ls_select_4567_n(1'b1),
        .ls_group_24_n(1'b1), .ls_group_34_n(1'b1), .gate_ls_write(1'b0),
        .start_in(start_in), .start_out(start_out), .card_test_reset(test_reset),
        .latched_store_n(1'b1), .clock_step(clock_step), .two_cycle_n(1'b1),
        .preempt(preempt), .allow_instruction(allow_instruction), .go_maintenance(go_maint),
        .mask_level5_n(1'b1), .level5_next_n(1'b1), .phase_a_sample_n(phase_a_n),
        .program_stop_n(stop_n), .hard_stop_n(hard_stop_n), .set_io_check(1'b0),
        .cc001_w121(c_n), .cc003_w131(i1_cd_n), .cc006_w183(t0_n), .cc006_w144(t1_n),
        .cc006_w221(t2_n), .cc008_w131(any_i), .cc004_w503(i1),
        .cc001_w551(xb_n), .cc001_w215(bx_n), .cc001_w537(da_n),
        .cc002_w153(cs1_c_n), .cc002_w147(cs2_c), .cc003_w209(i1_xb_n),
        .cc004_w339(cs1_n), .cc004_w504(i1_n), .cc007_w412(t01_n),
        .cc007_w414(cable_timing_n[1]), .cc007_w520(cable_timing_n[0]),
        .cc008_w156(steal_n), .cc008_w325(boundary_n), .cc008_w175(i23_n),
        .cc008_w503(wait_ind));
    cp007 timer (.w2(1'b1), .w11(t0_n), .w20(t2_n), .w29(1'b1),
        .w38(1'b0), .w47(1'b0), .w56(test_reset), .w65(phase_a_n),
        .w74(phase_b_n), .w83(ipl1_n), .w438(started_n), .w515(countdown_n));
    // No channel request, machine check, OUT 77/79 or normal ROS selected.
    cu010 control (.w2(request_ipl), .w5(reset_in), .w8(load_in), .w11(load_out),
        .w14(por), .w17(power_off), .w20(c_n), .w23(t0_n), .w26(t2_n),
        .w29(t1_n), .w32(any_i), .w35(started_n), .w38(countdown_n),
        .w41(1'b1), .w44(1'b1), .w47(1'b1), .w50(panel_n), .w53(status_b_n),
        .w56(tie_up), .w59(check_ipl), .w62(loaded), .w65(1'b0), .w68(1'b1), .w71(1'b1),
        .w142(reset_switch), .w568(not_init_n), .w221(por_out),
        .w126(active_reset), .w141(reset_switch_n), .w570(not_initialized),
        .w561(power_ipl_reset), .w552(phase1), .w589(phase23), .w575(phase3),
        .w407(ipl2), .w421(reset), .w512(ipl1_n), .w514(ipl1),
        .w582(bootstrap), .w583(bootstrap_n));

    // CU003 through CU007. Maintenance bids, machine checks and CPU
    // output strobes are inactive at this simulation boundary.
    wire start_reset, key_reset, tests_n, tests, go_n, start_n, store_ab;
    wire bid, store_steal, start_cd_n, step_n, stop_ind, compare_ind;
    wire check_mode, bypass_mode, test_ind, hard_ind, load_ind, step_test, scan_test_n;
    cu003 buttons (.w2(reg_n), .w6(storage_n), .w10(start_in), .w14(start_out),
        .w18(display_in), .w22(display_out), .w26(store_in), .w30(store_out),
        .w34(xb_n), .w38(bx_n), .w42(cs1_n), .w46(t01_n), .w50(steal_n),
        .w54(boundary_n), .w58(go_maint), .w62(1'b1), .w66(1'b1), .w70(panel_n),
        .w74(stop_n), .w78(start_reset), .w82(tests_n), .w86(key_reset),
        .w214(go_n), .w411(start_n), .w512(start_cd_n), .w523(bid),
        .w537(store_ab), .w553(store_steal));
    cu004 stops (.w2(compare_irq), .w6(compare_stop), .w10(stop_in), .w14(compare_store),
        .w18(xb_n), .w22(bx_n), .w26(cs1_c_n), .w30(i1_xb_n), .w34(i1_n),
        .w38(t0_n), .w42(i23_n), .w46(1'b1), .w50(1'b1), .w54(panel_n),
        .w58(phase_b_n), .w62(status_b_n), .w66(start_cd_n), .w70(step_n),
        .w74(hard_stop), .w78(tests), .w82(reset), .w86(1'b1),
        .w305(stop_n), .w425(stop_ind), .w504(compare_ind));
    cu005 modes (.w2(1'b1), .w11(not_process), .w20(phase_b_n),
        .w29(not_initialized), .w38(reset), .w47(1'b1), .w56(1'b1),
        .w65(1'b1), .w74(1'b1), .w83(1'b1), .w118(check_mode),
        .w204(test_ind), .w213(bypass_mode));
    cu006 checks (.w2(bypass_n), .w5(check_stop_n), .w8(step), .w11(check_in),
        .w14(1'b1), .w17(bx_n), .w20(t0_n), .w23(1'b1), .w26(1'b1),
        .w29(1'b1), .w32(1'b1), .w35(1'b1), .w38(panel_n), .w41(phase_a_n),
        .w44(bid), .w47(start_cd_n), .w50(check_mode), .w53(bypass_mode),
        .w56(step_test), .w59(clock_step), .w62(tests_n), .w65(tests),
        .w68(scan_test_n), .w71(active_reset), .w74(reset_switch_n), .w77(ipl2),
        .w80(power_ipl_reset), .w83(1'b1), .w86(1'b1), .w171(start_reset),
        .w189(step_n), .w203(hard_stop_n), .w239(check_ipl), .w246(load_ind),
        .w325(hard_ind), .w331(hard_stop), .w480(tie_up));
    cu007 maintenance (.w2(clk_step_n), .w6(pattern_n), .w10(single_scan_n),
        .w14(scan_n), .w18(single_test_n), .w22(xb_n), .w26(da_n),
        .w30(cs1_c_n), .w34(cs2_c), .w38(cs1_n), .w42(t0_n), .w46(set_sar),
        .w50(panel_n), .w54(go_n), .w58(start_n), .w62(store_ab), .w66(bid),
        .w70(store_steal), .w74(hard_stop_n), .w78(reset), .w82(bootstrap),
        .w153(step_test), .w160(clock_step), .w304(panel_store_n),
        .w231(scan), .w417(bid_maint), .w318(tests_n), .w319(tests), .w346(scan_test_n), .w439(key_reset));

    wire load_or_display;
    ap009 lights (.w2(ac_a), .w11(ac_b), .w20(lamp_test), .w29(1'b1),
        .w38(1'b0), .w47(chan1), .w56(chan2), .w65(panel_check), .w74(load_ind),
        .w83(1'b0), .w104(load_or_display), .load(load_lamp), .panel_active(panel_lamp));
    ap010 stop_lights (.w2(ac_a), .w10(ac_b), .w18(lamp_test), .w26(load_or_display),
        .w34(1'b1), .w42(1'b0), .w50(wait_ind), .w58(stop_ind), .w66(test_ind),
        .w74(hard_ind), .w82(1'b0), .wait_lamp(wait_lamp), .hard_stop(hard_stop_lamp),
        .test_lamp(test_lamp));
    ap012 status (.w2(lamp_test), .w6(ac_a), .w10(ac_b), .w14(1'b1),
        .w18(1'b0), .w22(1'b0), .w26(1'b0), .w30(1'b0), .w34(compare_ind),
        .w38(phase23), .w42(phase3), .w46(phase1), .w50(1'b0), .w54(1'b0),
        .w58(1'b0), .w62(1'b0), .w66(1'b0), .w70(1'b0), .w74(1'b0),
        .w78(1'b0), .w82(1'b0), .display_b(display_b));

    wire ros2_n;
    cu009 select_ros (.w2(1'b1), .w12(panel_n), .w22(bootstrap_n), .w205(ros2_n));

    // DJ011 selects ADBUS. Other Y sources are disabled.
    dj011 sar_10 (.w2(1'b0), .w7(1'b0), .w12(1'b0),
        .w17(adbus[10]), .w22(adbus[9]), .w27(adbus[8]),
        .w32(1'b0), .w37(1'b1), .w42(1'b1), .w47(1'b1), .w52(1'b0),
        .w57(set_sar), .w62(1'b0), .w67(1'b0), .w72(1'b0),
        .w77(1'b1), .w82(1'b1), .w87(1'b1),
        .w304(sar[8]), .w311(sar[9]), .w318(sar[10]));

    // DK971 selects ADBUS. Other Y sources are disabled.
    dk971 sar_7 (.w2(1'b0), .w7(1'b0), .w12(1'b0),
        .w17(ad_parity1), .w22(adbus[7]), .w27(adbus[6]),
        .w32(1'b0), .w37(1'b1), .w42(1'b1), .w47(1'b1), .w52(1'b0),
        .w57(set_sar), .w62(1'b0), .w67(1'b0), .w72(1'b0),
        .w77(1'b1), .w82(1'b1), .w87(1'b1),
        .w304(sar[6]), .w311(sar[7]), .w318(parity1));

    // DL001 selects ADBUS. Other Y sources are disabled.
    dl001 sar_5 (.w2(1'b0), .w7(1'b0), .w12(1'b0),
        .w17(adbus[5]), .w22(adbus[4]), .w27(adbus[3]),
        .w32(1'b0), .w37(1'b1), .w42(1'b1), .w47(1'b1), .w52(1'b0),
        .w57(set_sar), .w62(1'b0), .w67(1'b0), .w72(1'b0),
        .w77(1'b1), .w82(1'b1), .w87(1'b1),
        .w304(sar[3]), .w311(sar[4]), .w318(sar[5]));

    // DM001 selects ADBUS. Other Y sources are disabled.
    dm001 sar_2 (.w2(1'b0), .w7(1'b0), .w12(1'b0),
        .w17(adbus[2]), .w22(adbus[1]), .w27(adbus[0]),
        .w32(1'b0), .w37(1'b1), .w42(1'b1), .w47(1'b1), .w52(1'b0),
        .w57(set_sar), .w62(1'b0), .w67(1'b0), .w72(1'b0),
        .w77(1'b1), .w82(1'b1), .w87(1'b1),
        .w304(sar[0]), .w311(sar[1]), .w318(sar[2]));

    wire [7:0] alternate_data;
    cw001 #(.ROM_FILE(ROM_FILE)) alternate (
        .w2(gate_indata_n), .w9(ros2_n), .w16(sar[10]), .w23(sar[9]),
        .w30(sar[8]), .w37(sar[7]), .w44(sar[6]), .w51(sar[5]),
        .w58(sar[4]), .w65(sar[3]), .w72(sar[2]), .w79(sar[1]), .w86(sar[0]),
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

    ald_storage storage (.store_data(store_data), .memory_data(memory_data),
        .set_op(set_op), .write_data(write_data), .sense(sense), .op(op));
    ald_opcode opcode (.op(op), .t0(~t0_n), .i1_cd_n(i1_cd_n),
        .branch(branch), .exit_op(exit_op), .balr(balr));
endmodule
