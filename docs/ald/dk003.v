// 3705-II Volume III, page 44. Display registers.
module dk003 (
    input wire w2, w12, w22, w32, w42, w52, w62, w72, w82,
    output wire w204, w218
);
    wire w104, w111, w118, w125;
    ald_polarity_hold hold_104 (w2, w82, w104);
    ald_polarity_hold hold_111 (w12, w82, w111);
    ald_polarity_hold hold_118 (w2, w72, w118);
    ald_polarity_hold hold_125 (w12, w72, w125);
    assign w204 = (~w42 & ~w62) | (~w22 & ~w104) | (~w32 & ~w111);
    assign w218 = (~w22 & ~w118) | (~w32 & ~w125) | (~w42 & ~w52);
endmodule
