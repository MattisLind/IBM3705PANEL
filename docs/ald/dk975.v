// 3705-II Volume III, page 49. A register.
module dk975 (
    input wire w2, w7, w12, w17, w22, w27, w32, w37, w42, w47,
    input wire w52, w57, w62, w67, w72, w77, w82,
    output wire w125, w303, w304, w312, w313, w321
);
    wire w102, w109, w116, w202, w210, w219;
    assign w125 = ~w7;
    assign w102 = ~w37 & ~w57;
    assign w202 = w22 | w72 | w77 | w102;
    ald_polarity_hold hold_303 (w125, w2 ^ w202, w303);
    assign w304 = ~w303;
    assign w109 = ~w37 & ~w52;
    assign w210 = w12 | w17 | w62 | w67 | w109;
    ald_polarity_hold hold_312 (w125, w2 ^ w210, w312);
    assign w313 = ~w312;
    assign w116 = ~w37 & ~w47;
    assign w219 = w27 | w32 | w82 | w116;
    ald_polarity_hold hold_321 (w125, ~(w42 ^ w219), w321);
endmodule
