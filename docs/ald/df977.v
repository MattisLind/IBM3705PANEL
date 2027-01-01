// 3705-II Volume III, page 13. Carry lookahead and holdover.
module df977 (
    input wire w2, w12, w22, w32, w42, w52, w62, w72,
    output wire w302, w303, w406
);
    wire w102, w109, w202;
    assign w102 = ~(w22 ^ w42);
    assign w109 = ~(w32 ^ w52);
    assign w202 = (~w42 & ~w22) | (~w52 & ~w32 & ~w102);
    assign w303 = w202 | (~w2 & ~w102 & ~w109) | (~w62 & ~w72 & ~w102 & ~w109);
    assign w302 = ~w303;
    ald_polarity_hold hold_406 (w12, w303, w406);
endmodule
