// 3705-II ALD AA004, Volume II, PDF page 7.
// Adapter interface, cables 7 and 8
module aa004 (
    input wire w2, w4, w6, w8, w10, w12, w14,
    input wire w16, w18, w20, w22, w24, w26, w28,
    input wire w30, w32, w34, w36, w38, w40, w42,
    input wire w44, w46, w48, w50, w52, w54, w56,
    input wire w58, w60, w62, w64, w66, w68,
    output wire w102, w104, w106, w108, w110, w112, w114,
    output wire w117, w119, w121, w123, w125, w127, w129,
    output wire w131, w134, w136, w138, w140, w142, w144,
    output wire w146, w148, w150, w156, w158, w160, w163,
    output wire w165, w170, w172, w174, w177, w179, w181,
    output wire w183
);
    // DC
    assign w102 = w50;
    assign w104 = w54;
    assign w106 = w46;
    // DK
    assign w108 = w8;
    assign w110 = w10;
    assign w112 = w12;
    assign w114 = w14;
    // DH
    assign w117 = w42;
    assign w119 = w44;
    assign w121 = w44;
    assign w123 = w44;
    // DF
    assign w125 = w38;
    assign w127 = w28;
    assign w129 = w26;
    assign w131 = w30;
    // DL
    assign w134 = w16;
    assign w136 = w18;
    assign w138 = w20;
    // DD
    assign w140 = w58;
    assign w142 = w60;
    assign w144 = w66;
    assign w146 = w62;
    // DM
    assign w148 = w22;
    assign w150 = w24;
    // DE
    assign w156 = w68;
    assign w158 = w34;
    assign w160 = w36;
    // DG
    assign w163 = w40;
    assign w165 = w32;
    // DJ
    assign w170 = w2;
    assign w172 = w4;
    assign w174 = w6;
    // DB
    assign w177 = w56;
    assign w179 = w64;
    assign w181 = w48;
    assign w183 = w52;
endmodule
