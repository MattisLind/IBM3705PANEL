// 3705-II ALD AP015, Volume II, PDF page 38.
// Display A and B, byte 1 bits 4 to 7
module ap015 (
    input wire w2, w6, w10, w14, w18, w22, w26,
    input wire w30, w34, w38, w42, w46, w50, w54,
    input wire w58, w62, w66, w70, w74, w78, w82,
    input wire w86, w90,
    output wire [4:7] display_a, display_b
);
    // AC, AF, AJ, AM OR DOT groups, in bit order.
    wire w237 = w50 | w54 | w74 | w46 | w30;
    wire w229 = w58 | w78 | w18 | w34;
    wire w221 = w62 | w82 | w22 | w38;
    wire w212 = w66 | w86 | w70 | w26 | w42;
    wire w207 = w2 | w237;
    wire w202 = w2 | w229;
    wire w187 = w2 | w221;
    wire w182 = w2 | w212;
    // OR-ID, low-true driver outputs with valid rails.
    wire w158 = ~(w14 & ~w90 & w182);
    wire w164 = ~(w14 & ~w90 & w187);
    wire w170 = ~(w14 & ~w90 & w202);
    wire w176 = ~(w14 & ~w90 & w207);
    // CR and IND paths, with phases represented as enables.
    assign display_a[4] = w6 & ~w176;
    assign display_b[4] = w10 & ~w176;
    assign display_a[5] = w6 & ~w170;
    assign display_b[5] = w10 & ~w170;
    assign display_a[6] = w6 & ~w164;
    assign display_b[6] = w10 & ~w164;
    assign display_a[7] = w6 & ~w158;
    assign display_b[7] = w10 & ~w158;
endmodule
