// 3705-II Volume III, page 40. A register.
module dj015 (
    input wire w2, w8, w14, w20, w26, w32, w38, w44, w50, w56,
    input wire w62, w68, w74, w80, w86,
    output wire w125, w303, w304, w312, w313, w321, w322
);
    wire w102, w109, w116, w202, w210, w218;
    assign w125 = ~w8;
    assign w102 = ~w32 & ~w50;
    assign w202 = w26 | w80 | w86 | w102;
    ald_polarity_hold hold_303 (w125, w2 ^ w202, w303);
    assign w304 = ~w303;
    assign w109 = ~w32 & ~w44;
    assign w210 = w20 | w68 | w74 | w109;
    ald_polarity_hold hold_312 (w125, w2 ^ w210, w312);
    assign w313 = ~w312;
    assign w116 = ~w32 & ~w38;
    assign w218 = w14 | w56 | w62 | w116;
    ald_polarity_hold hold_321 (w125, w2 ^ w218, w321);
    assign w322 = ~w321;
endmodule
