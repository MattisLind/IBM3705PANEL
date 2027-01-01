// 3705-II Volume III, page 85. M bus, OP and SDR.
module dr991 (
    input wire w2, w12, w22, w32, w42, w52, w62, w72, w82,
    output wire w111, w203, w217, w317, w325, w326, w332, w333, w339, w346,
    output wire w504, w505
);
    wire w102, w116, w302, w403;
    assign w102 = ~w2 & ~w62;
    assign w111 = ~w2;
    assign w116 = ~w2 & ~w52;
    assign w203 = w82 | w102;
    assign w217 = w72 | w116;
    assign w302 = ~w203;
    assign w317 = ~w217;
    ald_polarity_hold hold_325 (w32, ~w203, w325);
    assign w326 = w325;
    ald_polarity_hold hold_332 (w32, ~w217, w332);
    assign w333 = w332;
    ald_polarity_hold hold_339 (w12, ~w203, w339);
    ald_polarity_hold hold_346 (w12, ~w217, w346);
    assign w403 = (~w302 & ~w111) | (~w42 & ~w2);
    ald_polarity_hold hold_504 (w22, ~w403, w504);
    assign w505 = ~w504;
endmodule
