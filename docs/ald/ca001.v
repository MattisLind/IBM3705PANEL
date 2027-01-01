// IBM 3705-II Volume II, PDF page 40. Ports use sheet-local wire numbers.
module ca001 (
    input wire w2, w4, w6, w8, w10, w12, w14,
    input wire w16, w18, w20, w22, w24, w26, w28,
    input wire w30, w32, w34, w36, w38, w40, w42,
    input wire w44, w46, w48, w50, w52, w54, w56,
    input wire w58, w60, w62,
    output wire w103, w124, w148, w158, w165, w404, w418,
    output wire w432
);
    wire w109, w137, w206, w230, w302, w316, w330;

    // BA
    assign w103 = w10;

    // AB
    assign w109 = ~(~w10 & ~w26 & ~w28);

    // AH
    assign w124 = ~w62;

    // AA
    assign w137 = ~w6 & ~w24 & w56 & (~w46 | w58);

    // AG
    ald_polarity_hold AG (w20, ~w10 & w32, w148);

    // BB
    assign w158 = ~w24 & ~w54;

    // BC
    assign w165 = ~w22 & ~w54;

    // BH
    assign w206 = ~((~w103 & ~w2) | (~w103 & ~w4));

    // CE
    assign w230 = (~w34 & ~w16) | (~w42 & ~w26 & ~w103);

    // CM
    assign w302 = (~w109 & ~w62) | (~w206 & ~w62 & ~w30);

    // CK
    assign w316 = (~w109 & ~w124) | (~w124 & ~w206 & ~w30);

    // AC
    assign w330 = w230 | w137;

    // AF
    assign w404 = w302 | (~w206 & ~w40);

    // AE
    assign w418 = w316 | (~w206 & ~w40);

    // AD
    assign w432 = w330 | (~w50 & ~w52) | (~w18 & ~w60) | (~w8 & ~w28) | (~w12 & ~w44) | (~w206 & ~w36) | (~w14 & ~w48) | (~w10 & ~w32 & ~w38 & ~w46);
endmodule
