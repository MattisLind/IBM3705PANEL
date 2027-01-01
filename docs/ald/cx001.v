// 3705-II Volume IIa, page 106. Scanner BAR control.
module cx001 (
    input wire w2, w6, w10, w14, w18, w22, w26, w30,
    input wire w34, w38, w42, w46, w50, w54, w58, w62,
    input wire w66, w70, w74, w78, w82,
    output wire w117, w144, w153, w305, w409, w410, w515, w546
);
    wire w102 = ~(w38 | ~w58);
    wire w109 = ~(w46 | ~w58);
    assign w117 = w515 | (~w2 & ~w26 & ~w50 & w82);
    wire w118 = ~w117;
    wire w126 = ~(w74 | w78);
    wire w131 = ~w10 & ~w30 & ~w34 & w58 & ~w62 & (w46 | ~w58);
    assign w144 = ~(~w2 & ~w26 & ~w54 & w82);
    assign w153 = ~w6 & ~w26 & ~w50 & w82;
    wire w207, w342, w402, w503, w539;
    assign w207 = ~((~w207 & ~w402) | (~w102 & ~w109 & ~w118));
    wire w237 = ~(w22 & ~w42 & ~w144);
    wire w303 = ~w305;
    ald_set_reset BF (w515 | (~w207 & ~w126), w70, w305);
    assign w342 = ~((~w14 & ~w237) | (~w46 & ~w342));
    assign w402 = ~w66 & ~w303;
    assign w409 = (w131 | w503) & (w74 | w78);
    assign w410 = ~w409;
    wire held;
    ald_set_reset BB (w70, w342, held);
    wire w439 = ~held;
    ald_set_reset BA (~w18 & ~w74 & ~w78 & w131, w402, w503);
    assign w515 = ~w18 & ~w410;
    ald_set_reset BC (w74, w439, w539);
    assign w546 = ~(~w439 & ~w539);
endmodule
