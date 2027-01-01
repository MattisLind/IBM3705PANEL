// 3705-II Volume IIa, page 108. Scanner requests and BAR.
module cx003 (
    input wire w2, w6, w10, w14, w18, w22, w26, w30,
    input wire w34, w38, w42, w46, w50, w54, w58, w62,
    input wire w66, w70, w74,
    output wire w103, w246, w306, w318, w325, w332, w339, w346,
    output wire w404, w474, w481
);
    assign w103 = ~w18 & ~w62;
    wire w146, w152, w159, w166, w203, w210, w217, w224, w231, w239;
    ald_polarity_hold AB (w74, ~w2, w146);
    ald_polarity_hold AC (w74, ~w6, w152);
    ald_polarity_hold AD (w74, ~w10, w159);
    ald_polarity_hold AE (w74, ~w14, w166);
    ald_polarity_hold BB (w103, ~w30, w203);
    ald_polarity_hold BC (w103, ~w34, w210);
    ald_polarity_hold BA (w103, ~w50, w217);
    ald_polarity_hold AH (w103, ~w46, w224);
    ald_polarity_hold AG (w103, ~w42, w231);
    ald_polarity_hold AF (w103, ~w38, w239);
    assign w246 = ~((~w58 & ~w146) | (~w54 & ~w152) |
                    (~w70 & ~w159) | (~w66 & ~w166));
    ald_set_reset CA (w203, w210, w306);
    wire w304 = ~w306;
    ald_polarity_hold BG (w26, w217, w318);
    ald_polarity_hold BF (w26, w224, w325);
    ald_polarity_hold BE (w26, w231, w332);
    ald_polarity_hold BD (w26, w239, w339);
    assign w346 = ~w18 & ~w246;
    assign w404 = ~w22 & ~w304;
    assign w474 = 1'b0;
    assign w481 = 1'b1;
endmodule
