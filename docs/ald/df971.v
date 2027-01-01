// 3705-II Volume III, page 9. TAR, Y bus and SAR.
module df971 (
    input wire w2, w7, w12, w17, w22, w27, w32, w37, w42, w47,
    input wire w52, w57, w62, w67, w72, w77, w82, w87,
    output wire w104, w111, w203, w218, w233, w304, w305, w311, w312, w318,
    output wire w319
);
    wire w118;
    ald_polarity_hold hold_104 (w37, w82, w104);
    ald_polarity_hold hold_111 (w37, w77, w111);
    ald_polarity_hold hold_118 (w37, ~w87, w118);
    assign w203 = ~((w22 | w52) & (w12 | w17) & (w27 | w72) & (w32 | ~w104));
    assign w218 = ~((w22 | w47) & (w32 | ~w111) & (w27 | w67) & (w7 | w17));
    assign w233 = ~((w22 | w57) & (w2 | w17) & (w27 | w62) & (w32 | w118));
    ald_polarity_hold hold_304 (w42, ~w203, w304);
    assign w305 = ~w304;
    ald_polarity_hold hold_311 (w42, ~w218, w311);
    assign w312 = ~w311;
    ald_polarity_hold hold_318 (w42, ~w233, w318);
    assign w319 = ~w318;
endmodule
