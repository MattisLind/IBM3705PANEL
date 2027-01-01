// 3705-II Volume III, page 18. TAR, Y bus and SAR.
module dg971 (
    input wire w2, w6, w10, w14, w18, w22, w26, w30, w34, w38,
    input wire w42, w46, w50, w54, w58, w62, w66, w70, w74,
    output wire w104, w118, w203, w218, w233, w304, w305, w311, w312, w325,
    output wire w326
);
    wire w111, w123;
    ald_polarity_hold hold_104 (w42, w66, w104);
    ald_polarity_hold hold_118 (w42, w70, w118);
    ald_polarity_hold hold_111 (w42, ~w74, w111);
    assign w123 = w62 | w10;
    assign w203 = ~((w30 | w50) & (w38 | ~w104) & (w6 | w34) & (w18 | w26));
    assign w218 = ~((w30 | w58) & (w14 | w26) & (w2 | w34) & (w38 | w111));
    assign w233 = ~((w30 | w54) & (w22 | w26) & (w34 | w123) & (w38 | ~w118));
    ald_polarity_hold hold_304 (w46, ~w203, w304);
    assign w305 = ~w304;
    ald_polarity_hold hold_311 (w46, ~w218, w311);
    assign w312 = ~w311;
    ald_polarity_hold hold_325 (w46, ~w233, w325);
    assign w326 = ~w325;
endmodule
