// 3705-II Volume III, page 82. M bus, OP, SDR and spare selector.
module dq002 (
    input wire w2, w8, w14, w20, w26, w32, w38, w44, w50, w56,
    input wire w62, w68, w74, w80, w86,
    output wire w153, w160, w203, w311, w325, w326, w327, w334, w341, w342,
    output wire w348, w349, w411, w416
);
    wire w102, w127, w223;
    assign w102 = ~w8 & ~w38;
    assign w127 = ~w8 & ~w32;
    assign w203 = w80 | w102;
    assign w223 = w86 | w127;
    assign w311 = 1'b1;
    ald_polarity_hold hold_325 (w26, ~w223, w325);
    assign w326 = ~w325;
    assign w327 = w326;
    ald_polarity_hold hold_334 (w14, ~w203, w334);
    ald_polarity_hold hold_341 (w14, ~w223, w341);
    assign w342 = ~w341;
    ald_polarity_hold hold_348 (w26, ~w203, w348);
    assign w349 = ~w348;
    ald_polarity_hold hold_411 (w20, w8 ? w311 : (w2 ? ~w203 : w50), w411);
    ald_polarity_hold hold_416 (w20, w8 ? w311 : (w2 ? w68 : w56), w416);
    assign w153 = ~w62;
    assign w160 = ~^{~w44, ~w62, ~w74};
endmodule
