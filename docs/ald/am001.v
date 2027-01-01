// 3705-II ALD AM001, Volume II, PDF page 22.
// Frame 1 FET memory interface, including unused exits
module am001 (
    input wire w2, w4, w6, w8, w10, w12, w14,
    input wire w16, w18, w20, w22, w24, w26, w28,
    input wire w30, w32, w34, w36, w38, w40, w42,
    input wire w44, w46, w48, w50, w52, w54, w56,
    input wire w58, w60, w62, w64, w66, w68, w70,
    input wire w72,
    output wire w102, w104, w106, w108, w110, w112, w114,
    output wire w116, w118, w120, w122, w125, w127, w129,
    output wire w132, w134, w136, w139, w141, w143, w146,
    output wire w148, w150, w153, w155, w157, w161, w163,
    output wire w165, w167, w169, w171, w173, w176, w178,
    output wire w180
);
    // DM
    assign w102 = w50;
    assign w104 = w52;
    assign w106 = w54;
    // DD
    assign w108 = w16;
    assign w110 = w18;
    assign w112 = w20;
    assign w114 = w22;
    // DF
    assign w116 = w30;
    assign w118 = w32;
    assign w120 = w34;
    assign w122 = w36;
    // DJ
    assign w125 = w66;
    assign w127 = w68;
    assign w129 = w70;
    // DL
    assign w132 = w44;
    assign w134 = w46;
    assign w136 = w48;
    // DC
    assign w139 = w10;
    assign w141 = w12;
    assign w143 = w14;
    // DH
    assign w146 = w60;
    assign w148 = w62;
    assign w150 = w64;
    // DK
    assign w153 = w72;
    assign w155 = w40;
    assign w157 = w42;
    // DG
    assign w161 = w38;
    assign w163 = w56;
    assign w165 = w58;
    // DB
    assign w167 = w2;
    assign w169 = w4;
    assign w171 = w6;
    assign w173 = w8;
    // DE
    assign w176 = w24;
    assign w178 = w26;
    assign w180 = w28;
endmodule
