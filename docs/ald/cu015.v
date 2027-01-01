// 3705-II Volume II, page 114. Service and program controlled interrupts.
module cu015 (
    input wire w2, w9, w16, w23, w30, w37, w44, w51,
    input wire w58, w65, w72, w79,
    output wire w105, w117, w127, w129, w140, w147, w204, w211,
    output wire w218
);
    ald_set_reset AC (~w16 & ~w23, w58 | (~w30 & ~w79), w105);
    wire w103 = ~w105;
    ald_set_reset AB (~w9 & ~w37, w58 | (~w30 & ~w72), w117);
    wire w115 = ~w117;
    ald_set_reset AA (~w2 & ~w37, w58 | (~w30 & ~w65), w129);
    assign w127 = ~w129;
    assign w140 = ~w44 & ~w79;
    assign w147 = ~w44 & ~w72;
    assign w204 = ~w51 & ~w103;
    assign w211 = ~w51 & ~w115;
    assign w218 = ~w51 & ~w127;
endmodule
