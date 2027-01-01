// 3705-II Volume II, page 80. Bid collection and interrupt inhibit.
module cp005 (
    input wire w2, w5, w8, w11, w14, w17, w20, w23, w26, w29, w32, w35, w38,
    input wire w41, w44, w47, w50, w53, w56, w59, w62, w65, w68, w71, w74,
    output wire w126, w204, w211, w232, w239, w304, w311
);
    wire w102 = w62 | w56;
    wire w109 = w41 | w44 | w32 | w38 | w71 | w50;
    wire w119 = ~(w14 | w17);
    wire w131 = w5 | w74;
    wire w137 = w65 | w68;
    assign w126 = w2 & ~w26;
    assign w204 = w8 | w102;
    assign w211 = w109 | (w2 & ~w11);
    assign w232 = w47 | w131;
    assign w239 = w23 | w137;
    assign w304 = w53 | w204;
    assign w311 = ~w29 & ~w211 & (w20 | w59) & (w35 | w119);
endmodule
