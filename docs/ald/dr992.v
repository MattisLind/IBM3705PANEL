// 3705-II Volume III, page 86. OP and SDR parity.
module dr992 (
    input wire w2, w5, w8, w11, w14, w17, w20, w23, w26, w29,
    input wire w32, w35, w38, w41, w44, w47, w50, w53, w56, w59,
    input wire w62, w65, w68, w71,
    output wire w139, w159, w326, w346, w352, w431, w445, w504, w505, w518
);
    wire w102, w110, w130, w202, w230, w303, w316, w325, w331, w403;
    wire w417;
    assign w102 = ~w11 & ~w32;
    assign w110 = ~(~w2 & (w44 ^ w53));
    assign w130 = ~w11 & ~w29;
    assign w139 = ~^{~w35, ~w38, ~w41, ~w47};
    assign w159 = ~w29;
    assign w202 = w71 | w102;
    assign w230 = w68 | w130;
    assign w303 = ^{w56, w202, ~w110};
    assign w316 = ~w202;
    ald_polarity_hold hold_325 (w20, ~w202, w325);
    assign w326 = w325;
    ald_polarity_hold hold_331 (w20, ~(~w8 & ~w230), w331);
    ald_polarity_hold hold_346 (w14, ~w202, w346);
    ald_polarity_hold hold_352 (w14, ~(~w8 & ~w230), w352);
    assign w403 = (~w59 & ~w303) | (~w11 & ~w26);
    assign w417 = (~w316 & ~w59) | (~w23 & ~w11);
    assign w431 = ^{~w50, ~w62, ~w65, ~w139, w325, ~w331};
    assign w445 = ~^{~w5, ~w346, w352};
    ald_polarity_hold hold_504 (w17, ~w403, w504);
    assign w505 = ~w504;
    ald_polarity_hold hold_518 (w17, ~w417, w518);
endmodule
