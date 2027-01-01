// 3705-II Volume II, page 103. Start, display and store pushbuttons.
module cu003 (
    input wire w2, w6, w10, w14, w18, w22, w26, w30,
    input wire w34, w38, w42, w46, w50, w54, w58, w62,
    input wire w66, w70, w74, w78, w82, w86,
    output wire w131, w167, w174, w181, w214, w411, w446, w453,
    output wire w464, w465, w512, w523, w537, w553, w560, w571
);
    wire w106, w132, w206, w307, w542;
    ald_set_reset AC (w10, w78 | w86, w106);
    wire w104 = ~w106;
    wire sample = ~w34 & ~w46;
    ald_polarity_hold CE (sample, ~w50, w132);
    assign w131 = ~w132;
    assign w167 = ~w2 & ~w66;
    assign w174 = ~w6 & ~w66;
    ald_polarity_hold CF (sample, w62, w181);
    ald_set_reset AD (w18, w86 | w106, w206);
    wire w204 = ~w206;
    assign w214 = ~(w58 & w82);
    ald_set_reset AF (w26 & ~w74, w86 | w106 | w206, w307);
    wire w305 = ~w307;
    wire w403 = ~(w106 | w206 | w307);
    wire w503 = ~(w14 & w22 & w30 & ~w70 & ~w403);
    wire w320;
    assign w320 = ~((~w503 & ~w38) | (~w403 & ~w320));
    wire w344 = w58 & w82 & ~w204;
    assign w411 = ~(~w320 & ~w104);
    wire w416 = w58 & ~w74 & w82 & ~w305;
    assign w446 = ~w2 & w344;
    ald_polarity_hold BH (sample, ~(~w2 & w344), w453);
    assign w464 = ~w6 & w344;
    assign w465 = ~w464;
    ald_polarity_hold BG (sample, ~(w58 & ~w74 & w82 & ~w411), w512);
    wire w538 = ~w537;
    assign w523 = (~w538 & ~w42) | (~w320 & ~w58 & ~w54);
    assign w537 = ~w6 & w416;
    ald_polarity_hold BD (sample, ~w6 & w416, w542);
    assign w553 = w542 | w132;
    ald_polarity_hold CB (sample, ~(~w2 & w416), w560);
    assign w571 = w446 | (~w2 & w416);
endmodule
