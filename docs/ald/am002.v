// 3705-II ALD AM002, Volume II, PDF page 23.
// Frame 1 FET memory interface, cables 32 and 33
module am002 (
    input wire w2, w4, w6, w8, w10, w12, w14,
    input wire w16, w18, w20, w22, w24, w26, w28,
    input wire w30, w32, w34, w36, w38, w40, w42,
    input wire w44, w46, w48, w50, w52, w54, w56,
    input wire w58, w60, w62, w64, w66, w68, w70,
    input wire w72,
    output wire w101, w103, w105, w107, w110, w112, w114,
    output wire w116, w119, w121, w123, w125, w127, w129,
    output wire w131, w133, w136, w138, w140, w143, w145,
    output wire w147, w150, w152, w154, w156, w158, w163,
    output wire w165, w171, w173, w175, w177, w179, w184,
    output wire w186
);
    // DD
    assign w101 = w54;
    assign w103 = w52;
    assign w105 = w50;
    assign w107 = w48;
    // DH
    assign w110 = w36;
    assign w112 = w34;
    assign w114 = w32;
    assign w116 = w30;
    // DA
    assign w119 = w18;
    assign w121 = w16;
    assign w123 = w14;
    assign w125 = w12;
    // DL
    assign w127 = w72;
    assign w129 = w70;
    assign w131 = w68;
    assign w133 = w66;
    // DE
    assign w136 = w46;
    assign w138 = w44;
    assign w140 = w42;
    // DB
    assign w143 = w10;
    assign w145 = w8;
    assign w147 = w6;
    // DM
    assign w150 = w64;
    assign w152 = w62;
    assign w154 = w60;
    // DF
    assign w156 = w40;
    assign w158 = w38;
    // DN
    assign w163 = w58;
    assign w165 = w56;
    // DJ
    assign w171 = w28;
    assign w173 = w26;
    assign w175 = w24;
    // DC
    assign w177 = w4;
    assign w179 = w2;
    // DK
    assign w184 = w22;
    assign w186 = w20;
endmodule
