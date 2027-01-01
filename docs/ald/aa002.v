// 3705-II ALD AA002, Volume II, PDF page 5.
// Adapter interface, cables 3 and 4
module aa002 (
    input wire w2, w4, w6, w8, w10, w12, w14,
    input wire w16, w18, w20, w22, w24, w26, w28,
    input wire w30, w32, w34, w36, w38, w40, w42,
    input wire w44, w46, w48, w50, w52, w54, w56,
    input wire w58, w60, w62, w64, w66, w68, w70,
    input wire w72,
    output wire w102, w104, w106, w108, w110, w112, w114,
    output wire w116, w118, w120, w122, w125, w127, w129,
    output wire w131, w133, w141, w143, w145, w148, w150,
    output wire w152, w154, w156, w158, w160, w163, w165,
    output wire w167, w169, w172, w174, w176, w179, w181,
    output wire w183
);
    // DE
    assign w102 = w50;
    assign w104 = w52;
    assign w106 = w54;
    // DM
    assign w108 = w16;
    assign w110 = w18;
    assign w112 = w20;
    assign w114 = w22;
    // DD
    assign w116 = w70;
    assign w118 = w68;
    assign w120 = w48;
    assign w122 = w46;
    // DH
    assign w125 = w30;
    assign w127 = w38;
    assign w129 = w32;
    assign w131 = w40;
    // DK
    assign w133 = w42;
    // DC
    assign w141 = w62;
    assign w143 = w64;
    assign w145 = w66;
    // DL
    assign w148 = w10;
    assign w150 = w12;
    assign w152 = w14;
    // DF
    assign w154 = w2;
    assign w156 = w4;
    assign w158 = w6;
    assign w160 = w8;
    // DB
    assign w163 = w72;
    assign w165 = w56;
    assign w167 = w58;
    assign w169 = w60;
    // DN
    assign w172 = w24;
    assign w174 = w26;
    assign w176 = w28;
    // DJ
    assign w179 = w36;
    assign w181 = w44;
    assign w183 = w34;
endmodule
