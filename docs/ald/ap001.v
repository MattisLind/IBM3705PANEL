// 3705-II ALD AP001, Volume II, PDF page 24.
// Panel data switches A, B and C
module ap001 (
    input wire w2, w12, w22, w32,
    input wire [0:3] a, b, c,
    output wire w160, w174, w188, w204, w218, w232, w246,
    output wire w253, w260, w268, w274, w279
);
    // Closed contacts are 1. Nibbles are indexed MSB first.
    wire w103 = w22; // BA, low-true gate B
    assign w246 = ~w103 & b[0]; // DL, T01
    assign w232 = ~w103 & b[1]; // DK, T02
    assign w218 = ~w103 & b[2]; // DJ, T04
    assign w204 = ~w103 & b[3]; // DM, T05
    assign w253 = ~w32 & c[0]; // GE, T01
    assign w188 = ~w32 & c[1]; // GF, T02
    assign w174 = ~w32 & c[2]; // GG, T04
    assign w160 = ~w32 & c[3]; // GH, T05
    // Low-true OR DOT inputs and outputs. A contacts T04 and T05.
    assign w268 = w2 & ~a[2];
    assign w260 = w12 & ~a[3];
    assign w279 = a[0]; // CB, unused
    assign w274 = a[1]; // CC, unused
endmodule
