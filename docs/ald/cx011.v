// 3705-II Volume IIa, page 116. CSB phase generator and clock check.
module cx011 (
    input wire w2, w12, w22, w32, w42,
    output wire w104, w119, w126, w127, w204, w205, w304, w305,
    output wire w317, w324, w325, w404, w411, w424, w504, w511,
    output wire w512, w518, w525
);
    wire w106, w120, w210, w216, w310, w318, w412, w417, w425, w505, w519;
    assign w104 = ~(~w304 & ~w505 & ~w411 & ~w119 & ~w317 & ~w518 & ~w216 & (~w2 | ~w12));
    assign w106 = w104;
    ald_polarity_hold AA (w32, ~w106, w204);
    assign w205 = ~w204;
    ald_polarity_hold BA (w22, w204, w304);
    assign w305 = ~w304;
    ald_polarity_hold phase01 (w32, w305, w404);
    ald_polarity_hold phase1 (w22, w404, w504);
    assign w505 = ~w504;
    ald_polarity_hold phase12 (w32, w504, w310);
    ald_polarity_hold phase2 (w22, ~w310, w411);
    assign w412 = ~w411;
    ald_polarity_hold phase23 (w32, ~w412, w511);
    assign w512 = ~w511;
    ald_polarity_hold phase3 (w22, ~w512, w119);
    assign w120 = ~w119;
    ald_polarity_hold phase34 (w32, w120, w210);
    ald_polarity_hold phase4 (w22, ~w210, w317);
    assign w318 = ~w317;
    ald_polarity_hold phase45 (w32, w318, w417);
    ald_polarity_hold phase5 (w22, ~w417, w518);
    assign w519 = ~w518;
    ald_polarity_hold phase56 (w32, ~w519, w126);
    assign w127 = ~w126;
    ald_polarity_hold phase6 (w22, w126, w216);
    ald_polarity_hold phase67 (w32, w216, w324);
    assign w325 = ~w324;
    ald_polarity_hold phase7 (w22, w324, w424);
    assign w425 = ~w424;
    assign w525 = ~w42 & ~^{w304, w505, w411, w119, w317, w518, w216, ~w425};
endmodule
