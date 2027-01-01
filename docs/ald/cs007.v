// 3705-II Volume II, page 101. Register strobes.
module cs007 (
    input wire w2, w5, w8, w11, w14, w17, w20, w23,
    input wire w26, w29, w32, w35, w38, w41, w44, w47,
    input wire w50, w53, w56, w59, w62, w65, w68, w71,
    output wire w165, w173, w181, w182, w253, w338, w345, w403,
    output wire w417, w424, w431
);
    wire w103 = ~w14 & ~w68;
    wire w109 = ~(w41 | w71);
    wire display;
    ald_set_reset BE ((~w2 & ~w29) | (~w5 & ~w29), w32 | w35, display);
    wire w152 = ~display;
    assign w165 = w35 | (~w2 & ~w29);
    assign w173 = w32 | (~w5 & ~w29);
    assign w181 = ~w8 & ~w23;
    assign w182 = w181;
    wire w203 = w50 | w103;
    assign w253 = ~w62 & ~w152;
    wire w303 = (~w14 & ~w17) | (~w11 & ~w23 & w203) |
                (~w11 & ~w23 & ~w109) | (~w23 & ~w59 & w65);
    wire w321 = ~w23 & ~w203;
    assign w338 = ~w26 & ~w203;
    assign w345 = ~w20 & w53 & ~w203;
    assign w403 = w56 | w303;
    assign w417 = ~w38 & w321;
    assign w424 = ~w47 & w321;
    assign w431 = ~w44 & w321;
endmodule
