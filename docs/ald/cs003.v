// 3705-II Volume II, page 97. TAR and local store control.
module cs003 (
    input wire w2, w4, w6, w8, w10, w12, w14, w16,
    input wire w18, w20, w22, w24, w26, w28, w30, w32,
    input wire w34, w36, w38, w40, w42, w44, w46, w48,
    input wire w50, w52, w54, w56, w58, w60, w62, w64,
    input wire w66, w68, w70, w72, w74,
    output wire w124, w146, w153, w504
);
    wire w102 = ~w4;
    wire w109 = w10 ^ ~w30;
    wire w116 = w12 ^ ~w32;
    assign w124 = w58 | w68 | w72;
    wire w130 = ~w16 & w74;
    wire w137 = ~(w54 | w56);
    assign w146 = ~(~w52 & ~w62);
    assign w153 = ~w28;
    wire w202 = (~w26 & ~w74) | (~w20 & ~w102 & ~w74);
    wire w223 = ~w124;
    wire w230 = (~w130 & ~w48) | (~w64 & ~w44 & ~w137);
    wire w302 = ~(w202 | w14 | ~w22 | w34 | (~w2 & ~w24 & ~w28 & ~w109 & ~w116));
    wire w323 = (~w44 & ~w223) | (~w18 & ~w36);
    wire w402 = ~w40 | (~w52 & ~w60) | (~w46 & ~w302);
    assign w504 = w230 | w323 | w50 | w402 | (~w6 & w70) |
                  (~w38 & w66) | (~w16 & ~w42) | (~w6 & ~w8);
endmodule
