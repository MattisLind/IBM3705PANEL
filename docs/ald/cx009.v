// 3705-II Volume IIa, page 114. Pre-BAR, BAR and input data.
module cx009 (
    input wire w2, w6, w10, w14, w18, w22, w26, w30,
    input wire w34, w38, w42, w46, w50, w54, w58, w62,
    input wire w66, w70, w74, w78, w82, w86, w90,
    output wire w167, w304, w305, w311, w318, w325, w332, w333,
    output wire w339, w340, w346, w347, w353, w360, w404, w411,
    output wire w418, w425, w432, w439, w446, w453, w460
);
    assign w167 = ~w2;
    wire w103;
    ald_polarity_hold pre0 (w18, ~w54, w103);
    wire w202 = (~w6 & ~w103) | (~w10 & ~w90);
    ald_polarity_hold bar0 (w14, ~w202, w304);
    assign w305 = ~w304;
    assign w404 = ~w2 & ~w304;
    wire w110;
    ald_polarity_hold pre1 (w18, ~w42, w110);
    wire w210 = (~w6 & ~w110) | (~w10 & ~w86);
    ald_polarity_hold bar1 (w14, ~w210, w311);
    assign w411 = ~w2 & ~w311;
    wire w118;
    ald_polarity_hold pre2 (w18, ~w30, w118);
    wire w218 = (~w6 & ~w118) | (~w10 & ~w82);
    ald_polarity_hold bar2 (w14, ~w218, w318);
    assign w418 = ~w2 & ~w318;
    wire w124;
    ald_polarity_hold pre3 (w18, ~w50, w124);
    wire w226 = (~w6 & ~w124) | (~w10 & ~w78);
    ald_polarity_hold bar3 (w14, ~w226, w325);
    assign w425 = ~w2 & ~w325;
    wire w131;
    ald_polarity_hold pre4 (w18, ~w38, w131);
    wire w234 = (~w6 & ~w131) | (~w10 & ~w74);
    ald_polarity_hold bar4 (w14, ~w234, w332);
    assign w333 = ~w332;
    assign w432 = ~w2 & ~w332;
    wire w139;
    ald_polarity_hold pre5 (w18, ~w26, w139);
    wire w242 = (~w6 & ~w139) | (~w10 & ~w70);
    ald_polarity_hold bar5 (w14, ~w242, w339);
    assign w340 = ~w339;
    assign w439 = ~w2 & ~w339;
    wire w145;
    ald_polarity_hold pre6 (w18, ~w46, w145);
    wire w250 = (~w6 & ~w145) | (~w10 & ~w66);
    ald_polarity_hold bar6 (w14, ~w250, w346);
    assign w347 = ~w346;
    assign w446 = ~w2 & ~w346;
    wire w152;
    ald_polarity_hold pre7 (w18, ~w34, w152);
    wire w258 = (~w6 & ~w152) | (~w10 & ~w62);
    ald_polarity_hold bar7 (w14, ~w258, w353);
    assign w453 = ~w2 & ~w353;
    wire w160;
    ald_polarity_hold pre8 (w18, ~w22, w160);
    wire w266 = (~w6 & ~w160) | (~w10 & ~w58);
    ald_polarity_hold bar8 (w14, w266, w360);
    assign w460 = ~w2 & w360;
endmodule
