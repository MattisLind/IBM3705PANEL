// 3705-II Volume II, page 110. CCU input data DOT connections.
module cu011 (
    input wire w2, w3, w5, w6, w8, w9, w11, w12,
    input wire w14, w15, w17, w18, w20, w21, w23, w24,
    input wire w26, w27, w29, w30, w32, w33, w35, w36,
    input wire w38, w39, w41, w42, w44, w45, w47, w48,
    input wire w50, w51, w53, w54, w56, w57, w59, w60,
    input wire w62, w63, w65, w66, w68, w69, w71, w72,
    input wire w74, w75, w77, w78, w80, w81, w83, w84,
    input wire w86, w87,
    output wire w104, w119, w131, w142, w154, w166, w177, w187,
    output wire w204, w215, w224, w232
);
    assign w104 = w15 | w87 | w42 | w51 | w29 | w71 | w65 | w69 | w39;
    assign w119 = w14 | w86 | w63 | w27 | w72 | w68 | w48 | w38;
    assign w131 = w12 | w84 | w36 | w26 | w53;
    assign w142 = w11 | w83 | w24 | w35 | w59 | w66 | w47;
    assign w154 = w9 | w81 | w60 | w33 | w54 | w30;
    assign w166 = w8 | w80 | w23 | w50 | w32;
    assign w177 = w6 | w78 | w21 | w45 | w41;
    assign w187 = w18;
    assign w204 = w5 | w77 | w20 | w44 | w62;
    assign w215 = w57 | w3 | w75;
    assign w224 = w56 | w2 | w74;
    assign w232 = w17;
endmodule
