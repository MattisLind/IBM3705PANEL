// 3705-II Volume III, page 51. Carry lookahead and holdover.
module dk977 (
    input wire w2, w12, w22, w32, w42, w52, w62, w72,
    output wire w204, w205, w305
);
    wire w102, w109;
    assign w102 = ~(w12 ^ w32);
    assign w109 = ~(w22 ^ w42);
    assign w205 = (~w12 & ~w32) | (~w62 & ~w102 & ~w109) | (~w22 & ~w42 & ~w102) | (~w52 & ~w72 & ~w102 & ~w109);
    assign w204 = ~w205;
    ald_polarity_hold hold_305 (w2, w205, w305);
endmodule
