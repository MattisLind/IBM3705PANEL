// 3705-II Volume II, page 111. CCU input data DOT connections.
module cu012 (
    input wire w2, w3, w4, w5, w6, w7, w8, w9,
    input wire w10, w12, w13, w14, w15, w16, w17, w18,
    input wire w19, w20, w22, w23, w24, w25, w26, w27,
    input wire w28, w29, w30, w32, w33, w34, w35, w36,
    input wire w37, w38, w39, w40, w42, w43, w44, w45,
    input wire w46, w47, w48, w49, w50, w52, w53, w54,
    input wire w55, w56, w57, w58, w59, w60, w62, w63,
    input wire w64, w65, w66, w67, w68, w69, w70, w72,
    input wire w73, w74, w75, w76, w77, w78, w79, w80,
    input wire w82, w83, w84, w85, w86, w87, w88, w89,
    input wire w90, w92,
    output wire w104, w118, w133, w148, w166, w182, w204, w220
);
    assign w104 = w3 | w16 | w45 | w26 | w85 | w77 | w68 | w32 | w59;
    assign w118 = w2 | w84 | w24 | w18 | w44 | w25 | w76 | w67 | w29 | w58;
    assign w133 = w9 | w92 | w22 | w40 | w53 | w56 | w49 | w75 | w37 | w66;
    assign w148 = w8 | w10 | w90 | w42 | w20 | w38 | w52 | w55 | w48 | w74 | w83 | w34 | w65;
    assign w166 = w64 | w7 | w12 | w89 | w19 | w36 | w50 | w54 | w47 | w73 | w82;
    assign w182 = w6 | w63 | w13 | w88 | w46 | w72 | w30 | w80 | w17;
    assign w204 = w62 | w5 | w14 | w87 | w28 | w33 | w23 | w57 | w70 | w39 | w79;
    assign w220 = w4 | w15 | w86 | w43 | w27 | w78 | w69 | w35 | w60;
endmodule
