// 3705-II Volume III, page 66. A register.
module dm005 (
    input wire w2, w7, w12, w17, w22, w27, w32, w37, w42, w47,
    input wire w52, w57, w62, w67, w72, w77, w82, w87,
    output wire w125, w303, w304, w312, w313, w321, w322
);
    wire w102, w109, w116, w202, w212, w221;
    assign w102 = ~w37 & ~w57;
    assign w109 = ~w37 & ~w52;
    assign w116 = ~w37 & ~w47;
    assign w125 = ~w7;
    assign w202 = w17 | w32 | w42 | w82 | w87 | w102;
    assign w212 = w12 | w27 | w72 | w77 | w109;
    assign w221 = w22 | w62 | w67 | w116;
    ald_polarity_hold hold_303 (w125, w2 ^ w202, w303);
    assign w304 = ~w303;
    ald_polarity_hold hold_312 (w125, w2 ^ w212, w312);
    assign w313 = ~w312;
    ald_polarity_hold hold_321 (w125, w2 ^ w221, w321);
    assign w322 = ~w321;
endmodule
