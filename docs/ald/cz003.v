// 3705-II Volume IIa, page 119. Halfword and byte carry.
module cz003 (
    input wire w2, w6, w10, w14, w18, w22, w26, w30, w34, w38, w42,
    input wire w46, w50, w54, w58, w62, w66, w70, w74,
    output wire w125, w138, w145, w153, w304, w305
);
    wire w102 = ~w62 & (w66 | w70);
    wire w109 = ~(w50 ^ ~w66);
    wire w116 = ~w58 & ~w66 & ~w70;
    wire w117 = ~w116;
    wire w126 = ~w30 & (~w66 | ~w70);
    assign w125 = ~w126;
    wire w132 = ~(w26 ^ ~w66);
    assign w138 = ~w70;
    assign w145 = ~w66;
    assign w153 = ~w18;
    wire held;
    // AH reset is permanently tied up (CZ004). The drawing uses
    // the inverted S exit. Model that exit with set priority while
    // S is asserted, otherwise XCR, OCR and NCR drive an unknown carry.
    ald_set_reset AH (w102, w46 & ~w102, held);
    wire w203 = ~held;
    wire w213 = ~((~w109 & ~w116) | (~w54 & ~w117));
    assign w305 = w38 | w42 | (~w18 & ~w109 & ~w125) |
                  (~w2 & ~w22 & ~w74) | (~w14 & ~w125 & ~w132) |
                  (~w10 & ~w34 & ~w203) | (~w213 & ~w10 & ~w125) |
                  (~w6 & ~w22 & ~w34 & ~w126);
    assign w304 = ~w305;
endmodule
