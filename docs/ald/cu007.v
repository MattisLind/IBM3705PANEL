// 3705-II Volume II, page 107. Panel storage tests and scans.
module cu007 (
    input wire w2, w6, w10, w14, w18, w22, w26, w30,
    input wire w34, w38, w42, w46, w50, w54, w58, w62,
    input wire w66, w70, w74, w78, w82,
    output wire w112, w125, w153, w160, w203, w231, w304, w318,
    output wire w319, w346, w404, w417, w439
);
    wire w102 = w46 & ~w74 & (w26 | w42 | w58);
    assign w153 = ~w26 & ~w42 & ~w58;
    wire clear_test = w50 | w78 | w82;
    ald_set_reset AD (w153, w18 | clear_test, w112);
    ald_set_reset AF (w153, w10 | clear_test, w125);
    ald_set_reset AB (w153, w2 | w50, w160);
    ald_set_reset AE (w153, w6 | clear_test | w102, w203);
    ald_set_reset AG (w153, w14 | clear_test | w102, w231);
    assign w304 = ~(w62 | w112 | w203);
    assign w319 = w112 | w203 | w125 | w231;
    assign w318 = ~w319;
    assign w346 = ~(w203 | w231);
    assign w404 = ~w38 & ~w304;
    assign w417 = w66 | w82 | w319;
    assign w439 = w34 | w78 | w82 | (~w22 & ~w318) | (~w30 & ~w54 & ~w70);
endmodule
