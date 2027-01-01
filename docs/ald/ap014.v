// 3705-II ALD AP014, Volume II, PDF page 37.
// Display A and B, byte 1 bits 0 to 3
module ap014 (
    input wire w2, w7, w12, w17, w22, w27, w32,
    input wire w37, w42, w47, w52, w57, w62, w67,
    input wire w72, w77, w82, w87,
    output wire [0:3] display_a, display_b
);
    // AC, AF, AJ, AM OR DOT groups, in bit order.
    wire w234 = w47 | w67 | w42;
    wire w228 = w52 | w72;
    wire w220 = w57 | w77 | w22 | w32;
    wire w212 = w62 | w82 | w27 | w37;
    wire w207 = w2 | w234;
    wire w202 = w2 | w228;
    wire w187 = w2 | w220;
    wire w182 = w2 | w212;
    // OR-ID, low-true driver outputs with valid rails.
    wire w158 = ~(w17 & ~w87 & w182);
    wire w164 = ~(w17 & ~w87 & w187);
    wire w170 = ~(w17 & ~w87 & w202);
    wire w176 = ~(w17 & ~w87 & w207);
    // CR and IND paths, with phases represented as enables.
    assign display_a[0] = w7 & ~w176;
    assign display_b[0] = w12 & ~w176;
    assign display_a[1] = w7 & ~w170;
    assign display_b[1] = w12 & ~w170;
    assign display_a[2] = w7 & ~w164;
    assign display_b[2] = w12 & ~w164;
    assign display_a[3] = w7 & ~w158;
    assign display_b[3] = w12 & ~w158;
endmodule
