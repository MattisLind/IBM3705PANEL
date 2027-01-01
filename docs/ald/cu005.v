// 3705-II Volume II, page 105. Test and check stop modes.
module cu005 (
    input wire w2, w11, w20, w29, w38, w47, w56, w65,
    input wire w74, w83,
    output wire w104, w118, w204, w213
);
    wire w106;
    ald_set_reset AA (w38 | (~w2 & ~w56), ~w2 & ~w65, w106);
    assign w104 = ~w106;
    ald_set_reset AB (w29, ~w2 & ~w47, w118);
    assign w204 = ~w20 & (w11 | w106);
    ald_set_reset AC (~w2 & ~w74, w38 | w104 | (~w2 & ~w83), w213);
endmodule
