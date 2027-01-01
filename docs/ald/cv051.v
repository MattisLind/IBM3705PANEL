// 3705-II Volume II, page 120. Store and protection key readout.
module cv051 (
    input wire w2, w6, w10, w14, w18, w22, w26, w30, w34, w38, w42, w46,
    input wire w50, w54, w58, w62, w66, w70, w74, w78, w82,
    output wire w146, w154, w162, w204, w212, w219, w227, w234, w242, w249, w257, w265
);
    wire w102 = w22 | w34 | w46 | w58;
    wire w116 = w18 | w30 | w42 | w54;
    wire w130 = w14 | w26 | w38 | w50;
    assign w146 = w70 | w82;
    assign w154 = w66 | w78;
    assign w162 = w62 | w74;
    assign w204 = w2 & ~w10 & w102;
    assign w212 = ~w102;
    assign w219 = w2 & ~w10 & w116;
    assign w227 = ~w116;
    assign w234 = w2 & ~w10 & w130;
    assign w242 = ~w130;
    assign w249 = w2 & ~w6 & w146;
    assign w257 = w2 & ~w6 & w154;
    assign w265 = w2 & ~w6 & w162;
endmodule
