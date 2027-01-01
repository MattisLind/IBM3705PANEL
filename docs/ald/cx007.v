// 3705-II Volume IIa, page 112. Scanner modulus and priority data.
module cx007 (
    input wire w2, w5, w8, w11, w14, w17, w20, w23,
    input wire w26, w29, w32, w35, w38, w41, w44, w47,
    input wire w50, w53, w56, w59, w62, w65, w68, w71,
    input wire w74,
    output wire w264, w271, w279, w287, w481, w504, w512, w532,
    output wire w539
);
    wire w104, w110, w117, w124, w132, w138, w145, w152, w160, w173, w188, w245, w251, w257;
    ald_polarity_hold modulus0 (w71, ~w2, w104);
    ald_polarity_hold modulus1 (w71, ~w5, w110);
    ald_polarity_hold modulus2 (w71, ~w8, w117);
    ald_polarity_hold modulus3 (w71, ~w11, w124);
    ald_polarity_hold modulus4 (w71, ~w14, w132);
    ald_polarity_hold modulus5 (w71, ~w17, w138);
    ald_polarity_hold modulus6 (w71, ~w20, w145);
    ald_polarity_hold modulus7 (w71, ~w23, w152);
    ald_polarity_hold counter160 (w74, w26, w160);
    ald_polarity_hold counter173 (w74, w47, w173);
    ald_polarity_hold counter188 (w74, ~w35, w188);
    ald_polarity_hold counter245 (w74, w41, w245);
    ald_polarity_hold counter251 (w74, ~w38, w251);
    ald_polarity_hold counter257 (w74, w44, w257);
    ald_polarity_hold counter279 (w74, ~w29, w279);
    ald_polarity_hold counter287 (w74, ~w32, w287);

    wire w202 = (~w56 & ~w104) | (~w53 & ~w110) | (~w68 & ~w117) | (~w62 & ~w124);
    wire w230 = (~w56 & ~w132) | (~w53 & ~w138) | (~w68 & ~w145) | (~w62 & ~w152);
    wire w231 = ~w230;
    assign w264 = w50 | w59;
    assign w271 = w59 | w65;
    wire w302 = w202 | w231 | w160;
    wire w365 = ~w173 & (w202 | w231);
    wire w379 = ~(w202 | w230 | w188);
    wire w402 = w302;
    wire w486 = ~(~w230 & ~w245);
    assign w481 = ~^{~w379, ~w486};
    assign w504 = w365 | w402;
    wire w520 = ~(w230 | w251);
    wire w525 = ~w230 & ~w257;
    assign w512 = (~w379 | w520) & (w379 | ~w525);
    assign w532 = w379 | w525;
    assign w539 = ~w160 & (w202 | w231);
endmodule
