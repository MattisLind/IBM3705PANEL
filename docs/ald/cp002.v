// 3705-II Volume II, page 77. Program bids, masks and interrupt address.
module cp002 (
    input wire w2, w5, w8, w11, w14, w17, w20, w23, w26, w29, w32, w35, w38,
    input wire w41, w44, w47, w50, w53, w56, w59, w62, w65, w68, w71, w74, w77,
    output wire w160, w180, w256, w266, w374, w404, w412, w474, w504, w513, w553, w567
);
    wire w102 = ~(w11 | (~w14 & ~w17));
    wire sample = w20 | (~w2 & ~w8 & ~w47 & ~w102);
    wire w203, w217, w230, w243;
    ald_polarity_hold BE (sample, ~w41, w203);
    ald_polarity_hold AM (sample, w38, w217);
    ald_polarity_hold BC (sample, ~w50, w230);
    ald_polarity_hold BA (sample, ~w44, w243);

    wire mask2, mask3, mask4, mask5, w379;
    ald_set_reset AB (~w56 & ~w68, w62 | (~w53 & ~w68), mask2);
    wire w109 = ~mask2;
    ald_set_reset AC (~w56 & ~w71, w62 | (~w53 & ~w71), mask3);
    wire w130 = ~mask3;
    ald_set_reset AD (~w56 & ~w74, w62 | (~w53 & ~w74), mask4);
    wire w144 = ~mask4;
    ald_set_reset AF (w62 | (~w53 & ~w77), ~w56 & ~w77, mask5);
    assign w266 = ~mask5;
    assign w256 = (~w53 & ~w65) | (~w59 & ~w379);
    assign w379 = (~w56 & ~w65) | (~w62 & ~w256);

    wire w302 = ~(w29 | (~w109 & ~w203));
    wire w323 = ~(w32 | (~w130 & ~w230));
    wire w337 = ~(w35 | (~w144 & ~w243));
    assign w374 = ~(w26 | w217);
    assign w404 = ~(~w26 & ~w217 & ~w302);
    wire w405 = ~w404;
    assign w504 = ~(~w26 & ~w217 & ~w323 & ~w405);
    wire w505 = ~w504;
    wire w309 = w26 | w217 | w405 | w505;
    assign w412 = ~(~w337 & ~w309);
    wire w413 = ~w412;
    assign w513 = ~(~w62 & ~w413 & ~w309);

    assign w160 = ~(~w5 & ~w23);
    assign w474 = ~w374 & ~w160;
    assign w553 = ~w160 & (w405 | w413);
    assign w567 = ~w160 & (w505 | w413);
    assign w180 = ~w17;
endmodule
