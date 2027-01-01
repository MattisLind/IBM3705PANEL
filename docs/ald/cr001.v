// 3705-II Volume II, page 87. P and Q registers.
module cr001 (
    input wire w2, w6, w10, w14, w18, w22, w26, w30,
    input wire w34, w38, w42, w46, w50, w54, w58, w62,
    input wire w66, w70, w74, w78, w82,
    output wire w102, w204, w211, w218, w225, w232, w239, w246,
    output wire w253, w260, w267, w274, w281, w288, w304, w311,
    output wire w318, w324, w331, w338, w345, w352, w359, w366,
    output wire w373, w380
);
    assign w102 = ~w2 & ~w6 & w10 & ~w14;
    assign w324 = ~w42;
    ald_polarity_hold P0 (w102, w22, w318);
    ald_polarity_hold P1 (w102, w26, w311);
    ald_polarity_hold P2 (w102, w30, w304);
    ald_polarity_hold P3 (w102, w34, w288);
    ald_polarity_hold P4 (w102, w38, w281);
    ald_polarity_hold P5 (w102, w42, w274);
    ald_polarity_hold P6 (w102, w46, w267);
    ald_polarity_hold P7 (w102, w50, w260);
    ald_polarity_hold P8 (w102, ~w54, w253);
    ald_polarity_hold P9 (w102, ~w58, w246);
    ald_polarity_hold P10 (w102, ~w62, w239);
    ald_polarity_hold P11 (w102, ~w66, w232);
    ald_polarity_hold P12 (w102, ~w70, w225);
    ald_polarity_hold P13 (w102, ~w74, w218);
    ald_polarity_hold P14 (w102, ~w78, w211);
    ald_polarity_hold P15 (w102, ~w82, w204);
    ald_polarity_hold Q0 (~w18, ~w54, w380);
    ald_polarity_hold Q1 (~w18, ~w58, w373);
    ald_polarity_hold Q2 (~w18, ~w62, w366);
    ald_polarity_hold Q3 (~w18, ~w66, w359);
    ald_polarity_hold Q4 (~w18, ~w70, w352);
    ald_polarity_hold Q5 (~w18, ~w74, w345);
    ald_polarity_hold Q6 (~w18, ~w78, w338);
    ald_polarity_hold Q7 (~w18, ~w82, w331);
endmodule
