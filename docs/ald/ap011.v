// 3705-II ALD AP011, Volume II, PDF page 34.
// Display A and B, byte X
module ap011 (
    input wire w2, w11, w20, w29, w38, w47, w56,
    input wire w65, w74, w83,
    output wire w202, w209,
    output wire [6:7] display_a, display_b
);
    wire w150 = w74 | w56;
    wire w102 = w20 | w38;
    wire w109 = w20 | w29;
    wire w140 = w20 | w150;
    wire w145 = w20 | w65;
    assign w202 = ~(w47 & ~w83 & w102); // unused
    assign w209 = ~(w47 & ~w83 & w109); // unused
    // OR-ID, low-true driver outputs with valid rails.
    wire w128 = ~(w47 & ~w83 & w140);
    wire w134 = ~(w47 & ~w83 & w145);
    // CR and IND paths, with phases represented as enables.
    assign display_a[6] = w2 & ~w134;
    assign display_b[6] = w11 & ~w134;
    assign display_a[7] = w2 & ~w128;
    assign display_b[7] = w11 & ~w128;
endmodule
