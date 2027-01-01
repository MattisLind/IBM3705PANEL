// 3705-II Volume II, page 109. Initial program load and reset.
module cu010 (
    input wire w2, w5, w8, w11, w14, w17, w20, w23,
    input wire w26, w29, w32, w35, w38, w41, w44, w47,
    input wire w50, w53, w56, w59, w62, w65, w68, w71,
    output wire w126, w133, w141, w142, w155, w221, w405,
    output wire w407, w421, w512, w514, w524, w552, w561, w568,
    output wire w570, w575, w582, w583, w589
);
    wire w102 = ~w8;
    wire w403, w503, w531;
    wire w107 = ~w56 | (~w512 & ~w32 & ~w407);
    wire w119 = ~(w2 | w59);
    assign w126 = w5 & ~w50;
    assign w133 = w62 | w65;
    assign w142 = w14 | w126;
    assign w141 = ~w142;
    wire w148 = ~w20 & ~w26;
    wire w149 = ~w148;
    assign w155 = ~w47 & ~w403;
    wire w202 = (~w44 & ~w71) | (~w102 & ~w50);
    wire w214 = ~(w107 | w17 | ~w141);
    assign w221 = w14;
    wire w303 = w202 | w14 | (~w23 & ~w119);
    wire w315;
    assign w315 = ~((~w149 & ~w214) | (~w315 & ~w148));
    ald_set_reset BE (w11 & ~w14 & ~w17 & ~w20 & ~w29 & ~w35 & ~w38 & ~w531,
                      w303 | (~w41 & ~w68), w407);
    assign w403 = ~w407;
    assign w405 = w407;
    assign w421 = ~w315;
    assign w503 = ~w26 & ~w403 & (w126 | w133);
    ald_set_reset BC (w303, w503, w514);
    assign w512 = ~w514;
    assign w524 = w421;
    ald_set_reset CD (w126, w514, w531);
    assign w552 = ~w53 & (w107 | w14);
    assign w561 = w107 | w14;
    assign w570 = w531 | w514 | w407;
    assign w568 = ~w570;
    assign w575 = ~w53 & ~w514 & ~w403;
    assign w582 = ~w512 & ~w403;
    assign w583 = ~w582;
    assign w589 = ~w53 & ~w403;
endmodule
