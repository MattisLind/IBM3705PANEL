// 3705-II Volume III, page 22. Carry lookahead and holdover.
module dg977 (
    input wire w2, w12, w22, w32, w42, w52, w62, w72,
    output wire w304, w305, w406
);
    wire w102, w109, w202;
    assign w102 = ~(w12 ^ w32);
    assign w109 = ~(w22 ^ w42);
    assign w202 = (~w32 & ~w12) | (~w42 & ~w22 & ~w102);
    assign w305 = w202 | (~w62 & ~w102 & ~w109) | (~w52 & ~w72 & ~w102 & ~w109);
    assign w304 = ~w305;
    ald_polarity_hold hold_406 (w2, w305, w406);
endmodule
