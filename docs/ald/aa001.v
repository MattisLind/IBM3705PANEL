// 3705-II ALD AA001, Volume II, PDF page 4.
// Adapter interface, cables 1 and 2
module aa001 (
    input wire w2, w4, w6, w8, w10, w12, w14,
    input wire w16, w18, w20, w22, w24, w26, w28,
    input wire w30, w32, w34, w36, w38, w40, w42,
    input wire w44, w46, w48, w50, w52, w54, w56,
    input wire w58, w60, w62, w64, w66, w68, w70,
    input wire w72,
    output wire w102, w104, w106, w109, w111, w113, w115,
    output wire w117, w119, w121, w123, w125, w127, w129,
    output wire w131, w133, w135, w137, w140, w142, w144,
    output wire w147, w149, w151, w154, w156, w158, w160,
    output wire w163, w165, w167, w169, w171, w173, w175,
    output wire w177
);
    // DE
    assign w102 = w24;
    assign w104 = w26;
    assign w106 = w28;
    // DL
    assign w109 = w70;
    assign w111 = w50;
    assign w113 = w52;
    // DD
    assign w115 = w16;
    assign w117 = w18;
    assign w119 = w20;
    assign w121 = w22;
    // DK
    assign w123 = w46;
    assign w125 = w48;
    assign w127 = w72;
    assign w129 = w68;
    // DF
    assign w131 = w30;
    assign w133 = w32;
    assign w135 = w34;
    assign w137 = w36;
    // DC
    assign w140 = w10;
    assign w142 = w12;
    assign w144 = w14;
    // DJ
    assign w147 = w40;
    assign w149 = w42;
    assign w151 = w44;
    // DH
    assign w154 = w66;
    assign w156 = w62;
    assign w158 = w64;
    assign w160 = w38;
    // DB
    assign w163 = w2;
    assign w165 = w4;
    assign w167 = w6;
    assign w169 = w8;
    // DM
    assign w171 = w54;
    assign w173 = w56;
    assign w175 = w58;
    assign w177 = w60;
endmodule
