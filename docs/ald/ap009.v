// 3705-II ALD AP009, Volume II, PDF page 32.
// Load, panel and channel indicators
module ap009 (
    input wire w2, w11, w20, w29, w38, w47, w56,
    input wire w65, w74, w83,
    output wire w104, load, panel_active, ccu_check, ch1_a, ch1_b, ch2_a, ch2_b
);
    assign w104 = w74 | w38; // AM DOT to AP010
    wire w141 = w20 | w104;
    wire w146 = w20 | w65;
    wire w151 = w20 | w56;
    wire w156 = w20 | w47;
    // OR-ID, low-true driver outputs with valid rails.
    wire w117 = ~(w29 & ~w83 & w141);
    wire w123 = ~(w29 & ~w83 & w146);
    wire w129 = ~(w29 & ~w83 & w151);
    wire w135 = ~(w29 & ~w83 & w156);
    // CR and IND paths, with phases represented as enables.
    assign load = w2 & ~w117;
    assign panel_active = w2 & ~w123;
    assign ccu_check = w11 & ~w123;
    assign ch2_a = w2 & ~w129;
    assign ch2_b = w11 & ~w129;
    assign ch1_a = w2 & ~w135;
    assign ch1_b = w11 & ~w135;
endmodule
