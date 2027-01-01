// Volume II CC section, connected by the printed sheet margin references.
module cc_timing_sheets #(parameter CS2_FROM_GO = 0, parameter RING_SEED = 1'bx) (
    input wire osc_8mhz, fet_memory, gate_display_a_n, load_store_n,
    input wire panel_store_n, reset, ls_select_1357_n, ls_select_2367_n,
    input wire ls_select_4567_n, ls_group_24_n, ls_group_34_n, gate_ls_write,
    input wire start_in, start_out, card_test_reset, latched_store_n,
    input wire clock_step, two_cycle_n, preempt, allow_instruction,
    input wire go_maintenance, mask_level5_n, level5_next_n, phase_a_sample_n,
    input wire program_stop_n, hard_stop_n, set_io_check,
    output wire cc001_w104, cc001_w105, cc001_w106, cc001_w113,
    output wire cc001_w114, cc001_w120, cc001_w121, cc001_w204,
    output wire cc001_w206, cc001_w213, cc001_w215, cc001_w222,
    output wire cc001_w223, cc001_w311, cc001_w318, cc001_w319,
    output wire cc001_w404, cc001_w405, cc001_w411, cc001_w412,
    output wire cc001_w518, cc001_w528, cc001_w535, cc001_w536,
    output wire cc001_w537, cc001_w544, cc001_w551, cc002_w103,
    output wire cc002_w110, cc002_w117, cc002_w124, cc002_w132,
    output wire cc002_w140, cc002_w147, cc002_w153, cc002_w159,
    output wire cc003_w110, cc003_w117, cc003_w124, cc003_w131,
    output wire cc003_w137, cc003_w145, cc003_w152, cc003_w159,
    output wire cc003_w166, cc003_w173, cc003_w180, cc003_w187,
    output wire cc003_w203, cc003_w209, cc003_w215, cc003_w221,
    output wire cc003_w227, cc003_w233, cc003_w239, cc003_w245,
    output wire cc004_w103, cc004_w205, cc004_w206, cc004_w213,
    output wire cc004_w239, cc004_w253, cc004_w338, cc004_w339,
    output wire cc004_w348, cc004_w409, cc004_w410, cc004_w419,
    output wire cc004_w420, cc004_w431, cc004_w432, cc004_w443,
    output wire cc004_w503, cc004_w504, cc004_w515, cc004_w522,
    output wire cc004_w531, cc004_w532, cc004_w538, cc004_w547,
    output wire cc005_w111, cc005_w112, cc005_w131, cc005_w205,
    output wire cc005_w213, cc005_w220, cc005_w304, cc006_w103,
    output wire cc006_w117, cc006_w131, cc006_w143, cc006_w144,
    output wire cc006_w149, cc006_w156, cc006_w168, cc006_w180,
    output wire cc006_w181, cc006_w182, cc006_w183, cc006_w188,
    output wire cc006_w204, cc006_w212, cc006_w213, cc006_w214,
    output wire cc006_w219, cc006_w220, cc006_w221, cc006_w222,
    output wire cc007_w224, cc007_w225, cc007_w408, cc007_w410,
    output wire cc007_w412, cc007_w413, cc007_w414, cc007_w415,
    output wire cc007_w513, cc007_w515, cc007_w517, cc007_w518,
    output wire cc007_w519, cc007_w520, cc007_w542, cc008_w121,
    output wire cc008_w130, cc008_w131, cc008_w141, cc008_w150,
    output wire cc008_w156, cc008_w163, cc008_w169, cc008_w175,
    output wire cc008_w224, cc008_w232, cc008_w244, cc008_w325,
    output wire cc008_w403, cc008_w404, cc008_w503
);
    cc001 #(.RING_SEED(RING_SEED)) sheet_cc001 (
        .w2(fet_memory), .w12(cc005_w131), .w22(cc006_w181),
        .w32(cc006_w219), .w42(gate_display_a_n), .w104(cc001_w104),
        .w105(cc001_w105), .w106(cc001_w106), .w113(cc001_w113),
        .w114(cc001_w114), .w120(cc001_w120), .w121(cc001_w121),
        .w204(cc001_w204), .w206(cc001_w206), .w213(cc001_w213),
        .w215(cc001_w215), .w222(cc001_w222), .w223(cc001_w223),
        .w311(cc001_w311), .w318(cc001_w318), .w319(cc001_w319),
        .w404(cc001_w404), .w405(cc001_w405), .w411(cc001_w411),
        .w412(cc001_w412), .w518(cc001_w518), .w528(cc001_w528),
        .w535(cc001_w535), .w536(cc001_w536), .w537(cc001_w537),
        .w544(cc001_w544), .w551(cc001_w551)
    );

    cc002 sheet_cc002 (
        .w2(cc001_w114), .w10(cc001_w106), .w18(cc001_w121),
        .w26(cc001_w319), .w34(cc004_w504), .w42(cc004_w339),
        .w50(cc005_w112), .w58(cc006_w182), .w66(cc006_w221),
        .w74(cc006_w143), .w82(gate_display_a_n), .w103(cc002_w103),
        .w110(cc002_w110), .w117(cc002_w117), .w124(cc002_w124),
        .w132(cc002_w132), .w140(cc002_w140), .w147(cc002_w147),
        .w153(cc002_w153), .w159(cc002_w159)
    );

    cc003 #(.CS2_FROM_GO(CS2_FROM_GO)) sheet_cc003 (
        .w2(cc001_w551), .w7(cc001_w518), .w12(cc001_w206),
        .w17(cc001_w215), .w22(cc001_w223), .w27(cc001_w537),
        .w32(cc004_w522), .w37(cc004_w239), .w42(cc004_w538),
        .w47(cc004_w348), .w52(cc004_w504), .w57(cc004_w410),
        .w62(cc004_w339), .w67(cc004_w213), .w72(cc004_w515),
        .w77(cc004_w547), .w82(cc004_w443), .w87(cc005_w112),
        .w110(cc003_w110), .w117(cc003_w117), .w124(cc003_w124),
        .w131(cc003_w131), .w137(cc003_w137), .w145(cc003_w145),
        .w152(cc003_w152), .w159(cc003_w159), .w166(cc003_w166),
        .w173(cc003_w173), .w180(cc003_w180), .w187(cc003_w187),
        .w203(cc003_w203), .w209(cc003_w209), .w215(cc003_w215),
        .w221(cc003_w221), .w227(cc003_w227), .w233(cc003_w233),
        .w239(cc003_w239), .w245(cc003_w245)
    );

    cc004 sheet_cc004 (
        .w2(cc005_w205), .w11(cc008_w150), .w20(cc008_w163),
        .w29(cc008_w141), .w38(cc008_w403), .w47(cc008_w404),
        .w56(cc008_w121), .w65(load_store_n), .w74(panel_store_n),
        .w83(reset), .w103(cc004_w103), .w205(cc004_w205),
        .w206(cc004_w206), .w213(cc004_w213), .w239(cc004_w239),
        .w253(cc004_w253), .w338(cc004_w338), .w339(cc004_w339),
        .w348(cc004_w348), .w409(cc004_w409), .w410(cc004_w410),
        .w419(cc004_w419), .w420(cc004_w420), .w431(cc004_w431),
        .w432(cc004_w432), .w443(cc004_w443), .w503(cc004_w503),
        .w504(cc004_w504), .w515(cc004_w515), .w522(cc004_w522),
        .w531(cc004_w531), .w532(cc004_w532), .w538(cc004_w538),
        .w547(cc004_w547)
    );

    cc005 sheet_cc005 (
        .w2(fet_memory), .w5(cc001_w204), .w8(cc001_w404),
        .w11(cc001_w405), .w14(cc001_w213), .w17(cc001_w411),
        .w20(cc001_w412), .w23(cc001_w222), .w26(cc001_w536),
        .w29(cc001_w215), .w32(cc004_w253), .w35(cc004_w239),
        .w38(cc004_w504), .w41(cc004_w420), .w44(cc004_w409),
        .w47(cc004_w103), .w50(cc004_w432), .w53(cc004_w339),
        .w56(cc004_w213), .w59(cc004_w532), .w62(cc004_w515),
        .w65(cc004_w206), .w68(cc004_w547), .w71(cc004_w443),
        .w74(cc006_w180), .w77(cc006_w188), .w80(cc008_w150),
        .w83(cc008_w163), .w111(cc005_w111), .w112(cc005_w112),
        .w131(cc005_w131), .w205(cc005_w205), .w213(cc005_w213),
        .w220(cc005_w220), .w304(cc005_w304)
    );

    cc006 sheet_cc006 (
        .w2(cc007_w408), .w11(cc007_w410), .w20(cc007_w513),
        .w29(cc007_w515), .w38(ls_select_1357_n), .w47(ls_select_2367_n),
        .w56(ls_select_4567_n), .w65(ls_group_24_n), .w74(ls_group_34_n),
        .w83(gate_ls_write), .w103(cc006_w103), .w117(cc006_w117),
        .w131(cc006_w131), .w143(cc006_w143), .w144(cc006_w144),
        .w149(cc006_w149), .w156(cc006_w156), .w168(cc006_w168),
        .w180(cc006_w180), .w181(cc006_w181), .w182(cc006_w182),
        .w183(cc006_w183), .w188(cc006_w188), .w204(cc006_w204),
        .w212(cc006_w212), .w213(cc006_w213), .w214(cc006_w214),
        .w219(cc006_w219), .w220(cc006_w220), .w221(cc006_w221),
        .w222(cc006_w222)
    );

    cc007 sheet_cc007 (
        .osc_8mhz(osc_8mhz), .w2(start_in), .w12(start_out),
        .w22(card_test_reset), .w32(cc001_w104), .w42(cc001_w311),
        .w52(latched_store_n), .w62(clock_step), .w224(cc007_w224),
        .w225(cc007_w225), .w408(cc007_w408), .w410(cc007_w410),
        .w412(cc007_w412), .w413(cc007_w413), .w414(cc007_w414),
        .w415(cc007_w415), .w513(cc007_w513), .w515(cc007_w515),
        .w517(cc007_w517), .w518(cc007_w518), .w519(cc007_w519),
        .w520(cc007_w520), .w542(cc007_w542)
    );

    cc008 sheet_cc008 (
        .w2(cc001_w537), .w5(cc001_w106), .w8(cc001_w121),
        .w11(cc004_w503), .w14(cc004_w504), .w17(cc004_w419),
        .w20(cc004_w409), .w23(cc004_w410), .w26(cc004_w103),
        .w29(cc004_w431), .w32(cc004_w432), .w35(cc004_w338),
        .w38(cc004_w531), .w41(cc004_w205), .w44(cc005_w111),
        .w47(cc006_w180), .w50(cc006_w221), .w53(load_store_n),
        .w56(two_cycle_n), .w59(preempt), .w62(allow_instruction),
        .w65(go_maintenance), .w68(mask_level5_n), .w71(level5_next_n),
        .w74(phase_a_sample_n), .w77(program_stop_n), .w80(hard_stop_n),
        .w83(set_io_check), .w121(cc008_w121), .w130(cc008_w130),
        .w131(cc008_w131), .w141(cc008_w141), .w150(cc008_w150),
        .w156(cc008_w156), .w163(cc008_w163), .w169(cc008_w169),
        .w175(cc008_w175), .w224(cc008_w224), .w232(cc008_w232),
        .w244(cc008_w244), .w325(cc008_w325), .w403(cc008_w403),
        .w404(cc008_w404), .w503(cc008_w503)
    );
endmodule
