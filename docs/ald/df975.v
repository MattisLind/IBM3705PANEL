// 3705-II Volume III, page 11. A register.
module df975 (
    input wire w2, w8, w14, w20, w26, w32, w38, w44, w50, w56,
    input wire w62, w68, w74, w80,
    output wire w125, w303, w304, w312, w313, w321
);
    wire w102, w109, w116, w202, w209, w216;
    assign w125 = ~w14;
    assign w102 = ~w26 & ~w44;
    assign w202 = w62 | w68 | w102;
    ald_polarity_hold hold_303 (w125, w8 ^ w202, w303);
    assign w304 = ~w303;
    assign w109 = ~w26 & ~w38;
    assign w209 = w74 | w80 | w109;
    ald_polarity_hold hold_312 (w125, w8 ^ w209, w312);
    assign w313 = ~w312;
    assign w116 = ~w26 & ~w32;
    assign w216 = w20 | w50 | w56 | w116;
    ald_polarity_hold hold_321 (w125, ~(w2 ^ w216), w321);
endmodule
