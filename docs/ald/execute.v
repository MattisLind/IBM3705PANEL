// Level 1, continuous run, FET memory. See README for the external ties.
// Numeric wire names identify the source sheet and its output terminal.
module ald_execute #(parameter ENABLE_OUT78=0, NATIVE_IPL=0) (
    input wire osc_8mhz, reset, test_reset, program_stop_n,
    input wire power_reset, load_button, sample_a, sample_b,
    output wire panel_reset, bootstrap, loaded, ipl1, ipl2,
    input wire [17:0] io_data,
    output wire [6:0] io_port,
    output wire io_read, io_write,
    input wire [15:0] sense,
    input wire [1:0] read_parity,
    input wire out78_n, out79_n, check_reset, start_cd_n,
    output wire [15:0] op,
    output wire [17:0] a, b, z, tar, sar, sdr,
    output wire [4:0] ls_address,
    output wire write_ls_n, set_op, set_sar, set_tar,
    output wire [2:0] set_sdr, check_error,
    output wire [3:0] abcd, phase,
    output wire [2:0] cycle,
    output wire storage_call_n,
    output wire [17:1] frame_address,
    output wire frame_call, frame_mem_reset, frame_store_new,
    output wire [15:0] write_data,
    output wire [1:0] write_parity,
    output wire hard_stop, check_ipl,
    output wire machine_check, last_cycle, branch_met, zero_cond, carry_cond
);
    wire hard_stop_n, test_mode_n;
    wire [2:0] zero, carry_hold, b_check_pins;
    wire [1:0] op_ok;
    wire ca001_w148, cs004_w420, sar1_ok, sar_xp;
    wire cc001_w104, cc001_w114, cc001_w120, cc001_w121, cc001_w206, cc001_w215, cc001_w223,
         cc001_w318, cc001_w319, cc001_w535, cc001_w536, cc001_w537, cc001_w551, cc002_w117,
         cc003_w117, cc003_w124, cc003_w131, cc003_w145, cc003_w152, cc003_w159, cc003_w166,
         cc003_w173, cc003_w180, cc003_w187, cc003_w203, cc003_w215, cc003_w221, cc003_w227,
         cc003_w233, cc003_w239, cc003_w245, cc004_w213, cc004_w339, cc004_w409, cc004_w431,
         cc004_w432, cc004_w443, cc004_w503, cc004_w515, cc004_w547, cc005_w213, cc006_w103,
         cc006_w117, cc006_w131, cc006_w143, cc006_w149, cc006_w156, cc006_w168, cc006_w181,
         cc006_w182, cc006_w188, cc006_w204, cc006_w212, cc006_w213, cc006_w214, cc006_w219,
         cc006_w221, cc007_w408, cc007_w412, cc007_w415, cc007_w518, cc007_w519, cc008_w130,
         cc008_w156, cc008_w163, cc008_w169, cc008_w175, cc008_w232;
    wire ca003_w103, ca003_w105, ca003_w107, ca003_w109, ca003_w117, ca003_w305, ca003_w317,
         ca003_w338, ca004_w122, ca004_w134, ca004_w146, ca004_w157, ca004_w171, ca004_w184,
         ca004_w211, ca004_w218, ca004_w225, ca004_w235, ca004_w304, cd001_w134, cd001_w249,
         cd001_w278, cd001_w309, cd001_w325, cd001_w339, cd001_w352, cd001_w357, cd001_w363, cd001_w371,
         cd001_w388, cd001_w409, cd002_w103, cd002_w112, cd002_w121, cd002_w131, cd002_w141, cd002_w150,
         cd002_w164, cd002_w171, cd002_w182, cd002_w203, cd002_w232, cd003_w117, cd003_w126,
         cd003_w202, cd003_w240, cd003_w245, cd003_w258, cd003_w272, cd003_w281, cd003_w289,
         cd003_w303, cd003_w373, cd003_w403, cd003_w439, cd003_w464, cd003_w470, cd003_w476,
         cd003_w484, cd003_w505, cd003_w511, cd003_w519, cd004_w111, cd004_w120, cd004_w127,
         cd004_w137, cd004_w144, cd004_w160, cd004_w168, cd004_w181, cd004_w189, cd004_w212,
         cd004_w221, cd004_w238;
    wire cl001_w104, cl001_w132;
    wire cl002_w104, cl002_w135, cl002_w143, cl002_w204;
    wire cl003_w117, cl003_w125, cl003_w132, cl003_w152, cl003_w172, cl003_w202;
    wire cl004_w260, cl004_w267, cl004_w274, cl004_w449, cl004_w456, cl004_w504, cl004_w532;
    wire cl005_w117, cl005_w145, cl005_w303, cl005_w503;
    wire cf003_w111, cf001_w125, cf002_w360, cf002_w381, cs006_w204;
    wire cf001_w104, cf001_w111, cf001_w118, cf001_w132, cf001_w139, cf001_w146, cf001_w153,
         cf001_w160, cf001_w167, cf001_w174, cf001_w181;
    wire cf002_w104, cf002_w105, cf002_w171, cf002_w172, cf002_w179, cf002_w203, cf002_w205,
         cf002_w207, cf002_w209, cf002_w211, cf002_w213, cf002_w215, cf002_w217, cf002_w260,
         cf002_w268, cf002_w270, cf002_w276, cf002_w283, cf002_w304, cf002_w311, cf002_w318, cf002_w325,
         cf002_w332, cf002_w339, cf002_w346, cf002_w353, cf002_w403;
    wire cf003_w103, cf003_w304, cf003_w332, cf003_w381, cf003_w460, cf003_w479, cf003_w504,
         cf003_w532, cf003_w539, cf003_w549;
    wire cf004_w105, cf004_w109, cf004_w115, cf004_w121, cf004_w122, cf004_w131, cf004_w141,
         cf004_w147, cf004_w154, cf004_w160, cf004_w166, cf004_w204, cf004_w214;
    wire cs002_w166, cs002_w172, cs002_w203, cs002_w305, cs002_w356, cs002_w453, cs002_w504,
         cs002_w545;
    wire cs003_w124, cs003_w146, cs003_w153, cs003_w504;
    wire cs004_w152, cs004_w174, cs004_w264, cs004_w404, cs004_w516;
    wire cs006_w124, cs006_w131, cs006_w138, cs006_w146, cs006_w156, cs006_w163, cs006_w169,
         cs006_w175, cs006_w181, cs006_w187, cs006_w241, cs006_w247, cs006_w253, cs006_w259,
         cs006_w265, cs006_w271, cs006_w277;
    wire cs007_w182, cs007_w338, cs007_w345, cs007_w403, cs007_w417, cs007_w424, cs007_w431;
    wire cz001_w103, cz001_w145, cz001_w152, cz001_w159, cz001_w166, cz001_w173, cz001_w206,
         cz001_w303, cz001_w304;
    wire cz002_w123, cz002_w139, cz002_w160, cz002_w253, cz002_w304, cz002_w332;
    wire cz003_w125, cz003_w138, cz003_w145, cz003_w153, cz003_w304, cz003_w305;
    wire cz004_w210, cz004_w438;
    wire cz005_w210;

    wire cc002_w124;
    wire allow_instruction, go_maint, preempt, level1_next_n, virgin_n, virgin_cd_n;
    wire force_12, level1_current_n, gate_irq_n, irq_addr4, steal_cd_n, cc008_w325, cs004_w304, byte_mode_n;
    wire [7:0] ros_byte;
    wire [17:0] indata;
    wire cq001_w204, cq001_w247, cq001_w254, cq001_w119, cq001_w133, cq001_w317;
    wire store_n, gate_inbus_n, output_sample_n, io_decode_disable, ls_enable, byte_select_n;
    assign io_port = {op[14:12],op[7:4]};
    wire cd001_w359, cd001_w361, cd001_w365, cd001_w367, cd001_w369;
    wire inbus_n;
    if (NATIVE_IPL) begin : panel
        wire out77_n, out79_panel_n;
        wire group7_n = ~(&io_port[6:4]);
        cq004 low_ports (.w2(cd001_w371), .w11(cd001_w357), .w20(cd001_w359),
            .w29(cd001_w361), .w38(cd001_w363), .w47(cd001_w365), .w56(group7_n),
            .w65(output_sample_n), .w74(cq001_w247), .w83(op[7]), .w203(out77_n));
        cq005 high_ports (.w2(~phase[3]), .w8(cd001_w371), .w14(cd001_w357),
            .w20(cd001_w359), .w26(cd001_w361), .w32(cd001_w363), .w38(cd001_w365),
            .w44(cd001_w367), .w50(cd001_w369), .w56(group7_n), .w62(cq001_w204),
            .w68(inbus_n), .w74(cq001_w247), .w80(~op[7]), .w224(out79_panel_n));
        // CU010 can request bootstrap a cycle before CP001 grants CS1.
        assign store_n = cq001_w317 | (bootstrap & cc004_w339);
        assign io_read = ~cq001_w247 & cd004_w168;
        assign io_write = ~output_sample_n & cd004_w168;
        ald_load load (
            .out77_n(out77_n), .out79_n(out79_panel_n), .z0_n(~z[15]), .z2_n(~z[13]),
            .power_reset(power_reset), .test_reset(test_reset), .load_button(load_button),
            .sample_a(sample_a), .sample_b(sample_b), .c_n(cc001_w121), .t0_n(~phase[3]),
            .t1_n(~phase[2]), .t2_n(cc006_w221), .xb_n(cc001_w551), .da_n(cc001_w537),
            .bx_n(cc001_w215), .t01_n(cc007_w412), .boundary_n(cc008_w325),
            .any_i(~cc008_w130), .hard_stop_n(hard_stop_n), .check_ipl(check_ipl),
            .cs1_n(cc004_w339), .steal_n(cc008_w156), .last_i_n(cc008_w232),
            .i1_xa_n(cc003_w239), .i1_b_n(cc002_w117), .i1_d_n(cc002_w124),
            .i1_xc_n(cc003_w180), .cd_n(cc001_w223), .gate_indata_n(cs004_w304),
            .sar(sar), .ros_byte(ros_byte), .reset(panel_reset), .bootstrap(bootstrap),
            .loaded(loaded), .ipl1(ipl1), .ipl2(ipl2), .preempt(preempt),
            .allow_instruction(allow_instruction), .go_maint(go_maint), .steal_cd_n(steal_cd_n),
            .virgin_n(virgin_n), .virgin_cd_n(virgin_cd_n), .level1_next_n(level1_next_n),
            .level1_current_n(level1_current_n), .gate_irq_n(gate_irq_n), .irq_addr4(irq_addr4));
        assign io_decode_disable = 1'b0;
        assign ls_enable = cs007_w338 & ~power_reset;
        assign byte_select_n = byte_mode_n;
        // CS004 selects CCU or adapter input. The first level-one ST
        // preserves R0, then forces address 0012 at I3.D (MLM Store).
        assign indata = (io_data & {18{io_read & (~gate_inbus_n | ~cs004_w304)}}) |
                        {10'b0, ros_byte | {3'b0,irq_addr4,4'b0} | ({8{force_12}} & 8'h12)};
    end else begin : standalone
        assign {panel_reset,bootstrap,loaded,ipl1,ipl2,go_maint,preempt} = 7'b0;
        assign {allow_instruction,virgin_n,virgin_cd_n,steal_cd_n,gate_irq_n} = 5'b11111;
        assign {level1_next_n,level1_current_n} = 2'b0;
        assign io_read = 1'b0;
        assign io_write = 1'b0;
        assign store_n = cq001_w317;
        assign io_decode_disable = 1'b1;
        assign ls_enable = cs007_w338;
        assign byte_select_n = 1'b1;
        assign indata = 18'b0;
    end
    // CQ001 combines instruction and bootstrap store requests.
    wire cc001_w518, cc001_w544;
    cq001 sheet_cq001 (
        .w2(1'b0), .w5(1'b0), .w8(1'b0), .w11(cc001_w518), .w14(cc001_w223),
        .w17(cc001_w121), .w20(cc001_w319), .w23(cc002_w124),
        .w26(cc003_w131), .w29(1'b1), .w32(~cc004_w503), .w35(cc004_w339),
        .w38(~cc006_w181), .w41(cc006_w221), .w44(cc007_w519), .w47(1'b1),
        .w50(cd001_w339), .w53(cd002_w232), .w56(cd003_w289), .w59(cd003_w464),
        .w62(cd003_w470), .w65(1'b1), .w68(set_sar), .w71(1'b1), .w74(1'b1),
        .w77(1'b1), .w80(steal_cd_n), .w83(1'b0), .w86(bootstrap), .w263(inbus_n), .w311(output_sample_n), .w204(cq001_w204), .w254(cq001_w254), .w247(cq001_w247), .w238(byte_mode_n),
        .w119(cq001_w119), .w133(cq001_w133), .w317(cq001_w317));

    cc_timing_sheets #(.RING_SEED(1'b0)) timing (
        .osc_8mhz(osc_8mhz), .fet_memory(1'b1), .gate_display_a_n(1'b1), .load_store_n(cd003_w245),
        .panel_store_n(1'b1), .reset(reset), .ls_select_1357_n(cl002_w104),
        .ls_select_2367_n(cl002_w135), .ls_select_4567_n(cl002_w143), .ls_group_24_n(cl004_w532),
        .ls_group_34_n(cl004_w504), .gate_ls_write(ls_enable), .start_in(1'b0), .start_out(1'b1),
        .card_test_reset(test_reset), .latched_store_n(cq001_w317), .clock_step(1'b0),
        .two_cycle_n(cd003_w403), .preempt(preempt), .allow_instruction(allow_instruction), .go_maintenance(go_maint),
        .mask_level5_n(1'b1), .level5_next_n(1'b1), .phase_a_sample_n(1'b1),
        .program_stop_n(program_stop_n), .hard_stop_n(hard_stop_n), .set_io_check(1'b0),
        .cc001_w104(cc001_w104), .cc001_w114(cc001_w114), .cc001_w120(cc001_w120),
        .cc001_w121(cc001_w121), .cc001_w206(cc001_w206), .cc001_w215(cc001_w215),
        .cc001_w223(cc001_w223), .cc001_w318(cc001_w318), .cc001_w319(cc001_w319),
        .cc001_w535(cc001_w535), .cc001_w536(cc001_w536), .cc001_w537(cc001_w537),
        .cc001_w544(cc001_w544), .cc001_w518(cc001_w518), .cc001_w551(cc001_w551), .cc002_w117(cc002_w117),
        .cc002_w124(cc002_w124), .cc003_w117(cc003_w117),
        .cc003_w124(cc003_w124), .cc003_w131(cc003_w131), .cc003_w145(cc003_w145),
        .cc003_w152(cc003_w152), .cc003_w159(cc003_w159), .cc003_w166(cc003_w166),
        .cc003_w173(cc003_w173), .cc003_w180(cc003_w180), .cc003_w187(cc003_w187),
        .cc003_w203(cc003_w203), .cc003_w215(cc003_w215), .cc003_w221(cc003_w221),
        .cc003_w227(cc003_w227), .cc003_w233(cc003_w233), .cc003_w239(cc003_w239),
        .cc003_w245(cc003_w245), .cc004_w213(cc004_w213), .cc004_w339(cc004_w339),
        .cc004_w409(cc004_w409), .cc004_w431(cc004_w431), .cc004_w432(cc004_w432),
        .cc004_w443(cc004_w443), .cc004_w503(cc004_w503), .cc004_w515(cc004_w515),
        .cc004_w547(cc004_w547), .cc005_w213(cc005_w213), .cc006_w103(cc006_w103),
        .cc006_w117(cc006_w117), .cc006_w131(cc006_w131), .cc006_w143(cc006_w143),
        .cc006_w149(cc006_w149), .cc006_w156(cc006_w156), .cc006_w168(cc006_w168),
        .cc006_w181(cc006_w181), .cc006_w182(cc006_w182), .cc006_w188(cc006_w188),
        .cc006_w204(cc006_w204), .cc006_w212(cc006_w212), .cc006_w213(cc006_w213),
        .cc006_w214(cc006_w214), .cc006_w219(cc006_w219), .cc006_w221(cc006_w221),
        .cc007_w408(cc007_w408), .cc007_w412(cc007_w412), .cc007_w415(cc007_w415),
        .cc007_w542(storage_call_n), .cc007_w518(cc007_w518), .cc007_w519(cc007_w519),
        .cc008_w130(cc008_w130), .cc008_w325(cc008_w325),
        .cc008_w156(cc008_w156), .cc008_w163(cc008_w163), .cc008_w169(cc008_w169),
        .cc008_w175(cc008_w175), .cc008_w232(cc008_w232));

    alu_decode_sheets decode (
        .ca001_w148(ca001_w148),
        .ca001_w6(cc001_w223), .ca001_w8(cc003_w180), .ca001_w10(cc003_w131), .ca001_w12(cc003_w173),
        .ca001_w14(cc003_w124), .ca001_w16(cc003_w166), .ca001_w18(cc003_w159), .ca001_w20(cc006_w182),
        .ca001_w22(cc008_w130), .ca001_w24(cc008_w169), .ca001_w50(cf002_w172), .ca001_w52(cl002_w204),
        .ca001_w54(1'b1), .ca001_w56(1'b1), .ca001_w58(1'b1), .ca001_w60(steal_cd_n), .ca001_w62(~op[8]),
        .ca002_w6(cc001_w551), .ca002_w8(cc003_w180), .ca002_w10(cc003_w131), .ca002_w12(cc003_w239),
        .ca002_w14(cc003_w124), .ca002_w16(cc003_w227), .ca002_w18(cc003_w203), .ca002_w20(cc003_w215),
        .ca002_w22(cc008_w156), .ca002_w24(cc008_w130), .ca002_w50(cs003_w124), .ca002_w52(1'b0),
        .ca002_w54(cz002_w123), .ca002_w56(cz003_w125), .ca002_w58(~op[14]), .ca002_w60(~op[13]),
        .ca002_w62(~op[8]), .ca003_w2(1'b0), .ca003_w10(cc001_w551), .ca003_w12(cc003_w180),
        .ca003_w14(cc003_w173), .ca003_w16(cc003_w124), .ca003_w18(cc003_w227), .ca003_w20(cc003_w187),
        .ca003_w22(cc006_w182), .ca003_w24(cc008_w130), .ca003_w46(bootstrap), .ca003_w48(sar[0]),
        .ca003_w50(~op[13]), .ca003_w52(~op[12]), .ca003_w54(~op[8]), .ca003_w56(~op[6]),
        .ca003_w58(~op[5]), .ca003_w60(~op[4]), .ca003_w62(~op[0]), .cd001_w2(1'b0),
        .cd001_w37(cz002_w139), .cd001_w42(~op[15]), .cd001_w47(~op[14]), .cd001_w52(~op[13]),
        .cd001_w57(~op[12]), .cd001_w62(~op[11]), .cd001_w67(~op[7]), .cd001_w72(~op[6]),
        .cd001_w77(~op[5]), .cd001_w82(~op[4]), .cd001_w87(~op[1]), .cd002_w2(cc001_w318),
        .cd002_w6(cc001_w535), .cd002_w10(cc008_w175), .cd002_w66(cz002_w139), .cd002_w70(~op[15]),
        .cd002_w74(~op[14]), .cd002_w78(~op[13]), .cd002_w82(~op[12]), .cd002_w86(~op[11]),
        .cd002_w90(~op[3]), .cd003_w2(cc001_w121), .cd003_w5(cc007_w519), .cd003_w44(io_decode_disable),
        .cd003_w47(1'b1), .cd003_w50(~op[11]), .cd003_w53(~op[6]), .cd003_w56(~op[5]),
        .cd003_w59(~op[4]), .cd003_w62(~op[3]), .cd003_w65(~op[2]), .cd003_w68(~op[1]),
        .cd003_w71(~op[0]), .cd004_w68(~op[8]), .ca003_w103(ca003_w103), .ca003_w105(ca003_w105),
        .ca003_w107(ca003_w107), .ca003_w109(ca003_w109), .ca003_w117(ca003_w117),
        .ca003_w305(ca003_w305), .ca003_w317(ca003_w317), .ca003_w338(ca003_w338),
        .ca004_w122(ca004_w122), .ca004_w134(ca004_w134), .ca004_w146(ca004_w146),
        .ca004_w157(ca004_w157), .ca004_w171(ca004_w171), .ca004_w184(ca004_w184),
        .ca004_w211(ca004_w211), .ca004_w218(ca004_w218), .ca004_w225(ca004_w225),
        .ca004_w235(ca004_w235), .ca004_w304(ca004_w304), .cd001_w134(cd001_w134),
        .cd001_w249(cd001_w249), .cd001_w278(cd001_w278), .cd001_w309(cd001_w309),
        .cd001_w359(cd001_w359), .cd001_w361(cd001_w361), .cd001_w365(cd001_w365),
        .cd001_w367(cd001_w367), .cd001_w369(cd001_w369),
        .cd001_w325(cd001_w325), .cd001_w339(cd001_w339), .cd001_w352(cd001_w352), .cd001_w357(cd001_w357),
        .cd001_w363(cd001_w363), .cd001_w371(cd001_w371), .cd001_w388(cd001_w388),
        .cd001_w409(cd001_w409), .cd002_w103(cd002_w103), .cd002_w112(cd002_w112),
        .cd002_w121(cd002_w121), .cd002_w131(cd002_w131), .cd002_w141(cd002_w141), .cd002_w150(cd002_w150),
        .cd002_w164(cd002_w164), .cd002_w171(cd002_w171), .cd002_w182(cd002_w182),
        .cd002_w203(cd002_w203), .cd002_w232(cd002_w232), .cd003_w117(cd003_w117),
        .cd003_w126(cd003_w126), .cd003_w202(cd003_w202), .cd003_w240(cd003_w240),
        .cd003_w245(cd003_w245), .cd003_w258(cd003_w258), .cd003_w272(cd003_w272),
        .cd003_w281(cd003_w281), .cd003_w289(cd003_w289), .cd003_w303(cd003_w303),
        .cd003_w373(cd003_w373), .cd003_w403(cd003_w403), .cd003_w439(cd003_w439),
        .cd003_w464(cd003_w464), .cd003_w470(cd003_w470), .cd003_w476(cd003_w476),
        .cd003_w484(cd003_w484), .cd003_w505(cd003_w505), .cd003_w511(cd003_w511),
        .cd003_w519(cd003_w519), .cd004_w111(cd004_w111), .cd004_w120(cd004_w120),
        .cd004_w127(cd004_w127), .cd004_w137(cd004_w137), .cd004_w144(cd004_w144),
        .cd004_w160(cd004_w160), .cd004_w168(cd004_w168), .cd004_w181(cd004_w181),
        .cd004_w189(cd004_w189), .cd004_w212(cd004_w212), .cd004_w221(cd004_w221),
        .cd004_w238(cd004_w238));

    cl001 sheet_cl001 (
        .w2(cc003_w180), .w8(cc003_w131), .w14(cc003_w173), .w20(cc003_w124), .w26(cc003_w227),
        .w32(cc003_w166), .w38(cd001_w352), .w44(cd003_w272), .w50(cd004_w111), .w56(cd004_w144),
        .w62(cd004_w120), .w68(cd004_w181), .w74(~op[10]), .w80(~op[9]), .w104(cl001_w104),
        .w132(cl001_w132));

    cl002 sheet_cl002 (
        .w2(cc003_w180), .w6(cc003_w131), .w10(cc003_w173), .w14(cc003_w124), .w18(cc003_w227),
        .w22(cc003_w166), .w26(cd001_w352), .w30(cd003_w272), .w34(cd004_w111), .w38(cd004_w127),
        .w42(cd004_w144), .w46(cd004_w120), .w50(cd004_w181), .w54(cl001_w132), .w58(cl001_w104),
        .w62(cl003_w172), .w66(cl003_w152), .w70(cl003_w132), .w74(cl004_w274), .w78(cl004_w267),
        .w82(cl004_w260), .w104(cl002_w104), .w135(cl002_w135), .w143(cl002_w143), .w204(cl002_w204));

    cl003 sheet_cl003 (
        .w2(ca003_w109), .w9(cc003_w180), .w16(cc003_w131), .w23(cc003_w227), .w30(cd002_w182),
        .w37(cd003_w126), .w44(cd003_w240), .w51(cd004_w221), .w58(cd004_w189), .w65(cd004_w160),
        .w72(~op[14]), .w79(~op[13]), .w86(~op[12]), .w117(cl003_w117), .w125(cl003_w125),
        .w132(cl003_w132), .w152(cl003_w152), .w172(cl003_w172), .w202(cl003_w202));

    cl004 sheet_cl004 (
        .w2(cc001_w121), .w6(cc001_w319), .w10(cc006_w221), .w14(cd001_w309), .w18(cd002_w150),
        .w22(cd004_w168), .w26(cl003_w117), .w30(cl005_w117), .w34(cl005_w145), .w38(1'b1), .w42(1'b1),
        .w46(1'b1), .w50(cq001_w204), .w54(cq001_w254), .w58(~op[12]), .w62(~op[7]), .w66(~op[6]), .w70(~op[5]),
        .w74(~op[4]), .w260(cl004_w260), .w267(cl004_w267), .w274(cl004_w274), .w449(cl004_w449),
        .w456(cl004_w456), .w504(cl004_w504), .w532(cl004_w532));

    cl005 sheet_cl005 (
        .w2(cc001_w206), .w4(cc003_w152), .w6(cc003_w131), .w8(cc003_w245), .w10(cc003_w145),
        .w12(cc003_w124), .w14(cc003_w233), .w16(cc003_w117), .w18(cc003_w221), .w20(cc006_w143),
        .w22(cd001_w249), .w24(cd002_w103), .w26(cd002_w112), .w28(cd002_w131), .w30(cd002_w150),
        .w32(cd002_w121), .w34(cd003_w272), .w36(cd003_w245), .w38(cd003_w289), .w40(cd004_w168),
        .w42(cd004_w144), .w44(cl003_w125), .w46(cl003_w202), .w48(level1_next_n), .w50(virgin_n), .w52(cs003_w146),
        .w54(1'b1), .w56(reset), .w58(cz001_w206), .w60(cz004_w210), .w62(cz005_w210),
        .w117(cl005_w117), .w145(cl005_w145), .w303(cl005_w303), .w503(cl005_w503));

    cf001 sheet_cf001 (
        .w125(cf001_w125),
        .w2(cf002_w179), .w8(cf002_w217), .w14(cf002_w203), .w20(cf002_w205), .w26(cf002_w207),
        .w32(cf002_w209), .w38(cf002_w211), .w44(cf002_w213), .w50(cf002_w215), .w56(cf002_w260),
        .w62(cf002_w171), .w68(cf004_w105), .w74(cf004_w115), .w80(cf004_w121), .w104(cf001_w104),
        .w111(cf001_w111), .w118(cf001_w118), .w132(cf001_w132), .w139(cf001_w139), .w146(cf001_w146),
        .w153(cf001_w153), .w160(cf001_w160), .w167(cf001_w167), .w174(cf001_w174), .w181(cf001_w181));

    cf002 sheet_cf002 (
        .w360(cf002_w360), .w381(cf002_w381),
        .w2(cc003_w180), .w6(cc003_w239), .w10(cc003_w124), .w14(cc003_w227), .w18(cc003_w203),
        .w22(cc003_w215), .w26(cd001_w249), .w30(cd002_w121), .w34(cd003_w126), .w38(cd003_w245),
        .w42(cd003_w373), .w46(cf003_w103), .w50(cf004_w109), .w54(cf004_w131), .w58(cf004_w204),
        .w62(cf004_w214), .w66(1'b0), .w70(byte_select_n), .w74(virgin_cd_n), .w78(~op[13]), .w82(~op[12]),
        .w86(~op[7]), .w104(cf002_w104), .w105(cf002_w105), .w171(cf002_w171), .w172(cf002_w172),
        .w179(cf002_w179), .w203(cf002_w203), .w205(cf002_w205), .w207(cf002_w207), .w209(cf002_w209),
        .w211(cf002_w211), .w213(cf002_w213), .w215(cf002_w215), .w217(cf002_w217), .w260(cf002_w260),
        .w270(cf002_w270), .w268(cf002_w268), .w276(cf002_w276), .w283(cf002_w283), .w304(cf002_w304), .w311(cf002_w311),
        .w318(cf002_w318), .w325(cf002_w325), .w332(cf002_w332), .w339(cf002_w339), .w346(cf002_w346),
        .w353(cf002_w353), .w403(cf002_w403));

    cf003 sheet_cf003 (
        .w111(cf003_w111),
        .w2(cc003_w131), .w5(cc003_w173), .w8(cc003_w124), .w11(cd002_w103), .w14(cd002_w112),
        .w17(cd002_w203), .w20(cd002_w171), .w23(cd003_w272), .w26(cd003_w281), .w29(cd003_w303),
        .w32(cd003_w484), .w35(cf002_w105), .w38(cf002_w403), .w41(cf002_w276), .w44(cf004_w147),
        .w47(cf004_w160), .w50(cf004_w166), .w53(cf004_w121), .w56(cf004_w122), .w59(cf004_w214),
        .w62(cs004_w174), .w65(~op[8]), .w68(~^sdr[15:8]), .w71(~op[7]), .w74(~op[0]),
        .w77(~^sdr[7:0]), .w103(cf003_w103), .w304(cf003_w304), .w332(cf003_w332), .w381(cf003_w381),
        .w460(cf003_w460), .w479(cf003_w479), .w504(cf003_w504), .w532(cf003_w532), .w539(cf003_w539),
        .w549(cf003_w549));

    wire sdr_x7_n;
    cf004 sheet_cf004 (
        .w2(ca003_w117), .w9(cc006_w204), .w16(cd003_w117), .w23(cd003_w303), .w30(cd003_w258),
        .w37(cd003_w505), .w44(cd003_w476), .w51(cd004_w221), .w58(cf002_w104), .w65(cf003_w103),
        .w72(~sdr[8]), .w79(~op[8]), .w86(sdr_x7_n), .w105(cf004_w105), .w109(cf004_w109),
        .w115(cf004_w115), .w121(cf004_w121), .w122(cf004_w122), .w131(cf004_w131), .w141(cf004_w141),
        .w147(cf004_w147), .w154(cf004_w154), .w160(cf004_w160), .w166(cf004_w166), .w204(cf004_w204),
        .w214(cf004_w214));

    cs002 sheet_cs002 (
        .w2(cc001_w215), .w5(cc004_w213), .w8(cc008_w163), .w11(cc008_w130), .w14(cd002_w182),
        .w17(cd003_w272), .w20(cd003_w519), .w23(cd003_w511), .w26(cd004_w212), .w29(cd004_w137),
        .w32(cd004_w238), .w35(1'b0), .w38(1'b1), .w41(1'b0), .w44(cs004_w152), .w47(cs006_w146),
        .w50(cs006_w277), .w53(cs006_w271), .w56(cs006_w265), .w59(cs006_w259), .w62(cs006_w253),
        .w65(cs006_w187), .w68(cs006_w131), .w71(1'b1), .w74(1'b0), .w77(1'b1), .w80(1'b0),
        .w83(reset), .w86(1'b0), .w89(sar[0]), .w166(cs002_w166), .w172(cs002_w172), .w203(cs002_w203),
        .w305(cs002_w305), .w356(cs002_w356), .w453(cs002_w453), .w504(cs002_w504), .w545(cs002_w545));

    cs003 sheet_cs003 (
        .w2(ca003_w103), .w4(ca003_w109), .w6(cc001_w206), .w8(cc005_w213), .w10(cd001_w409),
        .w12(cd001_w388), .w14(cd001_w309), .w16(cd001_w352), .w18(cd003_w126), .w20(cd003_w476),
        .w22(cd003_w439), .w24(cd003_w464), .w26(cd003_w470), .w28(cd004_w168), .w30(cl004_w456),
        .w32(cl004_w449), .w34(cl005_w303), .w36(cs006_w253), .w38(cs006_w187), .w40(cs006_w138),
        .w42(cs006_w131), .w44(cs006_w124), .w46(cs006_w181), .w48(cs006_w175), .w50(cs006_w169),
        .w52(cs006_w163), .w54(1'b0), .w56(1'b0), .w58(1'b0), .w60(1'b1), .w62(1'b1),
        .w64(program_stop_n), .w66(1'b0), .w68(1'b0), .w70(reset), .w72(bootstrap), .w74(cz002_w139),
        .w124(cs003_w124), .w146(cs003_w146), .w153(cs003_w153), .w504(cs003_w504));

    cs004 sheet_cs004 (
        .w2(cc001_w551), .w4(cc001_w537), .w6(cc003_w173), .w8(cc003_w227), .w10(cc003_w187),
        .w12(cc003_w159), .w14(cc003_w215), .w16(cc004_w432), .w18(cc008_w156), .w20(cd001_w249),
        .w22(cd001_w325), .w24(cd003_w281), .w26(cd003_w240), .w28(gate_irq_n), .w30(level1_current_n), .w32(cq001_w247),
        .w34(1'b0), .w36(1'b1), .w38(cs002_w172), .w40(cs002_w166), .w42(cs003_w153), .w44(cs006_w156),
        .w46(cs006_w247), .w48(cs006_w241), .w50(1'b0), .w52(1'b1), .w54(1'b0), .w56(virgin_cd_n), .w58(1'b0),
        .w60(1'b0), .w62(1'b0), .w64(reset), .w66(bootstrap), .w381(gate_inbus_n), .w367(force_12), .w304(cs004_w304), .w152(cs004_w152), .w174(cs004_w174),
        .w264(cs004_w264), .w420(cs004_w420), .w404(cs004_w404), .w516(cs004_w516));

    wire cs005_w401, cs005_w404, cs005_w405, cs005_w507, cs005_w525, cs005_w536, cs005_w546;
    cs005 sheet_cs005 (
        .w2(cc001_w215), .w10(cc003_w239), .w18(cc004_w339), .w26(~cc007_w408),
        .w34(cq001_w119), .w42(cq001_w133), .w50(cs002_w356), .w58(steal_cd_n), .w66(1'b0), .w74(bootstrap), .w82(sar[0]),
        .w401(cs005_w401), .w404(cs005_w404), .w405(cs005_w405), .w507(cs005_w507), .w525(cs005_w525),
        .w536(cs005_w536), .w546(cs005_w546));

    cs006 sheet_cs006 (
        .w204(cs006_w204),
        .w2(cc001_w551), .w8(cc001_w206), .w14(cc001_w215), .w20(cc001_w223), .w26(cc001_w537),
        .w32(cc004_w213), .w38(cc004_w515), .w44(cc004_w547), .w50(cc004_w443), .w56(cc005_w213),
        .w62(cd003_w272), .w68(cd003_w519), .w74(cd003_w511), .w80(cs004_w264), .w86(sar[0]),
        .w124(cs006_w124), .w131(cs006_w131), .w138(cs006_w138), .w146(cs006_w146), .w156(cs006_w156),
        .w163(cs006_w163), .w169(cs006_w169), .w175(cs006_w175), .w181(cs006_w181), .w187(cs006_w187),
        .w241(cs006_w241), .w247(cs006_w247), .w253(cs006_w253), .w259(cs006_w259), .w265(cs006_w265),
        .w271(cs006_w271), .w277(cs006_w277));

    cs007 sheet_cs007 (
        .w2(ca003_w105), .w5(ca003_w107), .w8(cc001_w536), .w11(cc001_w206), .w14(cc001_w215),
        .w17(cc002_w117), .w20(cc006_w188), .w23(cc007_w518), .w26(cl005_w503), .w29(1'b1), .w32(1'b0),
        .w35(1'b0), .w38(cs002_w305), .w41(cs002_w203), .w44(cs002_w545), .w47(cs002_w504),
        .w50(cs002_w453), .w53(cs003_w504), .w56(cs005_w401), .w59(cs006_w124), .w62(1'b1),
        .w65(1'b0), .w68(1'b1), .w71(reset), .w182(cs007_w182), .w338(cs007_w338), .w345(cs007_w345),
        .w403(cs007_w403), .w417(cs007_w417), .w424(cs007_w424), .w431(cs007_w431));

    cz001 sheet_cz001 (
        .w2(cd001_w134), .w6(cd002_w182), .w10(cd002_w150), .w14(cd002_w164), .w18(cd003_w202),
        .w22(cd003_w272), .w26(cd003_w505), .w30(cz002_w160), .w34(cz003_w138), .w38(cz003_w145),
        .w42(cz003_w153), .w46(~zero[2]), .w50(~zero[1]), .w54(~zero[0]), .w58(~op[14]), .w62(~op[13]),
        .w66(~op[12]), .w70(~op[8]), .w74(~op[6]), .w103(cz001_w103), .w145(cz001_w145),
        .w152(cz001_w152), .w159(cz001_w159), .w166(cz001_w166), .w173(cz001_w173), .w206(cz001_w206),
        .w303(cz001_w303), .w304(cz001_w304));

    wire [1:0] z_byte_p_n;
    cz002 sheet_cz002 (
        .w2(cc003_w245), .w5(cc003_w124), .w8(cc003_w117), .w11(cd001_w371), .w14(cd001_w357),
        .w17(cd001_w363), .w20(cd002_w182), .w23(cd002_w164), .w26(cd002_w171), .w29(cd003_w202),
        .w32(cd003_w272), .w35(cd003_w476), .w38(cz001_w145), .w41(cz001_w159), .w44(cz001_w173),
        .w47(cz001_w166), .w50(cz001_w103), .w53(cz001_w304), .w56(cz004_w438), .w59(z_byte_p_n[1]),
        .w62(carry_hold[1]), .w65(z_byte_p_n[0]), .w68(carry_hold[0]), .w71(~op[13]), .w74(~op[12]),
        .w77(~op[10]), .w80(~op[9]), .w83(~sdr[8]), .w86(~op[8]), .w89(~sdr[0]), .w123(cz002_w123),
        .w139(cz002_w139), .w160(cz002_w160), .w253(cz002_w253), .w304(cz002_w304), .w332(cz002_w332));

    cz003 sheet_cz003 (
        .w2(cd001_w371), .w6(cd001_w278), .w10(cd002_w164), .w14(cd003_w505), .w18(cd003_w484),
        .w22(cd003_w476), .w26(carry_hold[2]), .w30(cz001_w152), .w34(cz001_w304), .w38(cz002_w253),
        .w42(cz002_w304), .w46(cz004_w438), .w50(carry_hold[1]), .w54(carry_hold[0]), .w58(~op[8]),
        .w62(~op[6]), .w66(~op[5]), .w70(~op[4]), .w74(~sdr[0]), .w125(cz003_w125), .w138(cz003_w138),
        .w145(cz003_w145), .w153(cz003_w153), .w304(cz003_w304), .w305(cz003_w305));

    cz004 sheet_cz004 (
        .w2(cc007_w412), .w9(1'b0), .w16(1'b1), .w23(1'b1), .w30(1'b1), .w37(1'b1), .w44(1'b1),
        .w51(1'b1), .w58(z[10]), .w65(cz001_w303), .w72(cz001_w304), .w79(cz002_w332), .w86(~z[8]),
        .w210(cz004_w210), .w438(cz004_w438));

    cz005 sheet_cz005 (
        .w2(cc007_w412), .w8(1'b0), .w14(1'b1), .w20(1'b1), .w26(1'b1), .w32(1'b1), .w38(1'b1),
        .w44(1'b1), .w50(z[10]), .w56(cz002_w332), .w62(cz003_w304), .w68(cz003_w305),
        .w74(cz004_w438), .w80(~z[9]), .w210(cz005_w210));

    assign abcd = {cc001_w104, ~cc001_w114, cc001_w120, cc001_w318};
    assign phase = {cc006_w181, cc006_w143, cc006_w219, ~cc006_w188};
    assign cycle = {cc004_w503, cc004_w409, cc004_w431};
    assign last_cycle = ~cc008_w232;
    assign branch_met = cl005_w303;
    assign zero_cond = ~cz004_w210;
    assign carry_cond = ~cz005_w210;

    assign ls_address = {cc006_w168, cc006_w156, cc006_w103, cc006_w117, cc006_w131};
    assign write_ls_n = cc006_w149;
    assign set_op = cs007_w403;
    assign set_sar = cs007_w182;
    assign set_tar = cs007_w345;
    assign set_sdr = {cs007_w417, cs007_w431, cs007_w424};
    wire [15:0] force_a = {
        cf002_w353, cf002_w346, cf002_w339, cf002_w332, cf002_w325, cf002_w318 | cf002_w270,
        cf002_w311 | cf002_w268, cf002_w304 | cf002_w283,
        cf001_w181 | cf001_w104, cf001_w174, cf001_w167, cf001_w160, cf001_w153, cf001_w146, cf001_w139, cf001_w111};
    // CS005 byte 0 is the high byte (DS002), byte 1 the low (DS004).
    // Frame 1 FET storage. CM003's unused high frame selects are low.
    // Diagnostic output 79 is inactive. CC007's raw call stays observable.
    wire mem_reset, store_new, call_n, call, allow_diag_n, reset_diag;
    wire [2:0] sp, sdr_p;
    cm001 sheet_cm001 (
        .w2(cc001_w223), .w12(cc001_w544), .w22(cc001_w319), .w32(~cc006_w181),
        .w42(cc006_w221), .w52(storage_call_n), .w62(store_n),
        .w72(cs002_w356), .w82(reset), .w203(mem_reset), .w304(call_n), .w310(store_new));
    cm003 sheet_cm003 (
        .w2(mem_reset), .w11(store_new), .w20(call_n), .w29(1'b0), .w38(1'b0),
        .w47(1'b1), .w56(1'b1), .w65(reset), .w74(sp[2]), .w83(~z[12]),
        .w104(reset_diag), .w118(sar_xp), .w136(call), .w203(allow_diag_n));
    ald_frame_address address_pins (
        .sar(sar), .parity1(sp[0]), .reset(reset), .call(call), .mem_reset(mem_reset),
        .mem_store_new(store_new), .bad_address(cs002_w356), .allow_diag_n(allow_diag_n),
        .reset_diag(reset_diag), .sar1_ok(sar1_ok), .frame_address(frame_address), .frame_call(frame_call),
        .frame_mem_reset(frame_mem_reset), .frame_store_new(frame_store_new));

    wire [15:0] store_data, gated_sense;
    wire [1:0] store_p_n, sense_p, sdr_error_n;
    // CK001 has no reset pin. Diagnostic fixtures initialize it with OUT 78.
    wire force_a_error, force_z_error, force_store_error;
    wire [7:0] force_b;
    if (ENABLE_OUT78) begin : diagnostic
        wire load_mask, fire_n;
        ck001 sheet_ck001 (
            .w2(cc001_w206), .w8(cc001_w114), .w14(cc001_w223), .w20(cc002_w124),
            .w26(cc003_w245), .w32(~cycle[1]), .w38(cc004_w213), .w44(cd003_w464),
            .w50(out78_n), .w56(test_mode_n), .w62(~z[7]), .w68(~z[6]),
            .w74(~z[5]), .w80(~z[4]), .w180(load_mask), .w339(force_store_error),
            .w348(force_a_error), .w374(fire_n), .w504(force_z_error));
        ck002 sheet_ck002 (
            .w2(load_mask), .w11(fire_n), .w20(~z[15]), .w29(~z[14]),
            .w38(~z[13]), .w47(~z[12]), .w56(~z[11]), .w65(~z[10]),
            .w74(~z[9]), .w83(~z[8]), .w204(force_b[7]), .w211(force_b[6]),
            .w218(force_b[5]), .w225(force_b[4]), .w232(force_b[3]),
            .w239(force_b[2]), .w246(force_b[1]), .w253(force_b[0]));
    end else begin : normal
        assign {force_a_error,force_z_error,force_store_error,force_b} = 11'b0;
    end
    ald_store store (
        .force_store_error(force_store_error),
        .sdr(sdr), .sdr_p(sdr_p), .gate_x(cs004_w264), .inhibit0(cs005_w404),
        .inhibit1(cs005_w405), .store_data(store_data), .store_p_n(store_p_n),
        .sdr_error_n(sdr_error_n));
    ald_frame_data data_pins (
        .memory_data(sense), .memory_parity(read_parity), .gate_sense_n({cs005_w536,cs005_w507}),
        .store_data(store_data), .store_p_n(store_p_n), .write_data(write_data),
        .write_parity(write_parity), .sense(gated_sense), .sense_p(sense_p));
    ald_datapath data (
        .bad_address(cs002_w356),
        .z_byte_p_n(z_byte_p_n), .sdr_x7_n(sdr_x7_n),
        .force_b(force_b), .force_a_error(force_a_error), .force_z_error(force_z_error),
        .op_ok(op_ok), .b_check_pins(b_check_pins),
        .force_ap({cf002_w381,cf002_w360,cf001_w125}), .complement_ap1_n(cs006_w204), .block_sdr(cf003_w111),
        .sense_parity({sense_p[0],sense_p[1]}), .sp(sp), .sdr_p(sdr_p),
        .ls_address(ls_address), .write_ls_n(write_ls_n), .gate_y(~cs004_w516),
        .set_lar(1'b0), .gate_lar(1'b0), .adbus(indata),
        .gate_tar(~cs004_w404), .set_tar(set_tar), .set_sar(set_sar),
        .sense(gated_sense), .force_a(force_a), .set_sdr(set_sdr),
        .gate_z({~cs005_w546, ~cs005_w525}), .sdr_parity_to_a({cf003_w504, cf003_w532}),
        .set_op(set_op), .set_ab(~cc007_w415), .gate_sar(~cs004_w174),
        .complement_a(~ca004_w304), .shift_right(cf004_w166),
        .gate_sdr(~{cf003_w460, cf003_w479, cf003_w304, cf003_w549, cf003_w332, cf003_w539, cf003_w381}),
        .shift_0(~cf004_w154), .shift_1(~cf004_w141), .force_one(cf001_w118), .force_two(cf001_w132),
        .alu_and({ca004_w184, ca004_w171, ca004_w157}),
        .alu_or({ca004_w146, ca004_w134, ca004_w122}),
        .alu_add({ca004_w218, ca004_w235, ca004_w225}),
        .set_z({cc006_w212, cc006_w213, cc006_w214}), .carry_in(ca004_w211),
        .exclusive_or_all(ca003_w305), .cross_lo_hi(~ca003_w317), .cross_hi_lo(~ca003_w338),
        .a(a), .b(b), .z(z), .sar(sar), .tar(tar), .sdr(sdr), .op(op),
        .zero(zero), .carry_hold(carry_hold), .check_error(check_error));

    // CU006 w203 drives CC008. W239 remains at the IPL boundary.
    wire inhibit_sdr;
    if (NATIVE_IPL) begin : ipl_check
        cr003 sheet_cr003 (
            .w2(cd002_w141), .w12(1'b0), .w22(1'b0), .w32(ipl2),
            .w42(bootstrap), .w104(inhibit_sdr));
    end else assign inhibit_sdr = 1'b0;
    ald_storage_checks checks (
        .inhibit_sdr(inhibit_sdr),
        .out79_n(out79_n), .check_reset(check_reset), .start_cd_n(start_cd_n),
        .z(z[7:0]), .hard_stop_n(hard_stop_n), .hard_stop(hard_stop),
        .check_ipl(check_ipl), .test_mode_n(test_mode_n),
        .osc(osc_8mhz), .reset(reset), .phase(phase), .a_time(cc001_w104),
        .bx_n(cc001_w215), .any_i_n(cc008_w130), .inhibit_b(ca001_w148),
        .io_inhibit_n(cs004_w420), .sar(sar), .sar_xp(sar_xp), .sar0_p(sp[1]),
        .sar1_ok(sar1_ok), .op_ok(op_ok), .sdr_ok(sdr_error_n),
        .alu_error(check_error), .b_check_pins(b_check_pins), .machine_check(machine_check));
endmodule
