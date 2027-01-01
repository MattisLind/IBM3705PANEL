// 3705-II Volume III, page 73. M bus, OP, SDR and spare selector.
module dn002 (
    input wire w2, w9, w16, w23, w30, w37, w44, w51, w58, w65,
    input wire w72, w79,
    output wire w203, w311, w325, w326, w327, w334, w341, w342, w348, w349,
    output wire w411, w416
);
    wire w102, w127, w223;
    assign w102 = ~w9 & ~w44;
    assign w127 = ~w9 & ~w37;
    assign w203 = w72 | w102;
    assign w223 = w79 | w127;
    assign w311 = 1'b1;
    ald_polarity_hold hold_325 (w30, ~w223, w325);
    assign w326 = ~w325;
    assign w327 = w326;
    ald_polarity_hold hold_334 (w16, ~w203, w334);
    ald_polarity_hold hold_341 (w16, ~w223, w341);
    assign w342 = ~w341;
    ald_polarity_hold hold_348 (w30, ~w203, w348);
    assign w349 = ~w348;
    ald_polarity_hold hold_411 (w23, w9 ? w311 : (w2 ? ~w203 : w51), w411);
    ald_polarity_hold hold_416 (w23, w9 ? w311 : (w2 ? w65 : w58), w416);
endmodule
