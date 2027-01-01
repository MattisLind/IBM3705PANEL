// 3705-II ALD AA003, Volume II, PDF page 6.
// Adapter interface, cables 5 and 6
module aa003 (
    input wire w2, w4, w6, w8, w10, w12, w14,
    input wire w16, w18, w20, w22, w24, w26, w28,
    input wire w30, w32, w34, w36, w38, w40, w42,
    input wire w44, w46, w48, w50, w52, w54, w56,
    input wire w58, w60, w62, w64, w66, w68, w70,
    input wire w72,
    output wire w102, w104, w109, w114, w116, w118, w120,
    output wire w122, w124, w126, w128, w130, w132, w134,
    output wire w136, w138, w141, w143, w145, w147, w149,
    output wire w151, w155, w157, w159, w161, w164, w166,
    output wire w168, w171, w173, w175, w177, w180, w182,
    output wire w184
);
    // DL
    assign w102 = w50;
    assign w104 = w52;
    // DN
    assign w109 = w48;
    // DN
    assign w114 = w68;
    // DD
    assign w116 = w16;
    assign w118 = w18;
    assign w120 = w20;
    assign w122 = w22;
    // DK
    assign w124 = w64;
    assign w126 = w46;
    assign w128 = w44;
    assign w130 = w72;
    // DF
    assign w132 = w30;
    assign w134 = w32;
    assign w136 = w34;
    assign w138 = w36;
    // DC
    assign w141 = w10;
    assign w143 = w12;
    assign w145 = w14;
    // DM
    assign w147 = w38;
    assign w149 = w40;
    assign w151 = w42;
    // DB
    assign w155 = w2;
    assign w157 = w4;
    assign w159 = w6;
    assign w161 = w8;
    // DJ
    assign w164 = w60;
    assign w166 = w56;
    assign w168 = w62;
    // DH
    assign w171 = w58;
    assign w173 = w54;
    assign w175 = w66;
    assign w177 = w70;
    // DE
    assign w180 = w24;
    assign w182 = w26;
    assign w184 = w28;
endmodule
