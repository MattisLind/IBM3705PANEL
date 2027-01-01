// 3705-II Volume IIa, page 111. Substitution control register and modified counter.
module cx006 (
    input wire w2, w7, w12, w17, w22, w27, w32, w37,
    input wire w42, w47, w52, w57, w62, w67, w72, w77,
    input wire w82, w87,
    output wire w446, w447, w455, w464, w473, w482, w504, w532,
    output wire w539
);
    wire w104, w110, w117, w124, w203, w211, w219, w227;
    ald_polarity_hold AA (w7, ~w72, w104);
    ald_polarity_hold AB (w7, ~w77, w110);
    ald_polarity_hold AC (w7, ~w82, w117);
    ald_polarity_hold AD (w7, ~w87, w124);
    wire sample = ~w2 & ~w67;
    ald_polarity_hold AE (sample, ~w104, w203);
    ald_polarity_hold AF (sample, ~w110, w211);
    ald_polarity_hold AG (sample, ~w117, w219);
    ald_polarity_hold AH (sample, ~w124, w227);
    wire w302 = ~((~w17 & ~w47 & ~w203) | (~w12 & ~w47 & ~w211) |
                  (~w17 & ~w42 & ~w219) | (~w12 & ~w42 & ~w227));
    wire w402 = ~w27 & ~w302;
    assign w446 = ~w52 & (w27 | w302);
    assign w447 = ~w446;
    assign w455 = ~(~w37 & (w27 | w302));
    assign w464 = ~(~w57 & (w27 | w302));
    assign w473 = ~(w32 | w402);
    assign w482 = ~(w62 | w402);
    assign w504 = ~(w42 ^ w402);
    assign w532 = ~(w12 ^ w402);
    assign w539 = ~(w22 ^ w402);
endmodule
