// 3705-II ALD AP012, Volume II, PDF page 35.
// Display A and B, byte 0 bits 0 to 3
module ap012 (
    input wire w2, w6, w10, w14, w18, w22, w26,
    input wire w30, w34, w38, w42, w46, w50, w54,
    input wire w58, w62, w66, w70, w74, w78, w82,
    output wire [0:3] display_a, display_b
);
    // AC, AF, AJ, AM OR DOT groups, in bit order.
    wire w236 = w50 | w66 | w18 | w34;
    wire w229 = w54 | w70 | w22;
    wire w221 = w58 | w74 | w30 | w38;
    wire w212 = w62 | w78 | w26 | w42 | w46;
    wire w207 = w2 | w236;
    wire w202 = w2 | w229;
    wire w187 = w2 | w221;
    wire w182 = w2 | w212;
    // OR-ID, low-true driver outputs with valid rails.
    wire w158 = ~(w14 & ~w82 & w182);
    wire w164 = ~(w14 & ~w82 & w187);
    wire w170 = ~(w14 & ~w82 & w202);
    wire w176 = ~(w14 & ~w82 & w207);
    // CR and IND paths, with phases represented as enables.
    assign display_a[0] = w6 & ~w176;
    assign display_b[0] = w10 & ~w176;
    assign display_a[1] = w6 & ~w170;
    assign display_b[1] = w10 & ~w170;
    assign display_a[2] = w6 & ~w164;
    assign display_b[2] = w10 & ~w164;
    assign display_a[3] = w6 & ~w158;
    assign display_b[3] = w10 & ~w158;
endmodule
