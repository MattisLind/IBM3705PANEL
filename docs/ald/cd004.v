// IBM 3705-II Volume II, PDF page 55. Ports use sheet-local wire numbers.
module cd004 (
    input wire w2, w4, w6, w8, w10, w12, w14,
    input wire w16, w18, w20, w22, w24, w26, w28,
    input wire w30, w32, w34, w36, w38, w40, w42,
    input wire w44, w46, w48, w50, w52, w54, w56,
    input wire w58, w60, w62, w64, w66, w68,
    output wire w111, w120, w127, w137, w144, w152, w160,
    output wire w167, w168, w174, w181, w189, w212, w221,
    output wire w228, w238, w304
);
    wire w102, w202;

    // AD
    assign w102 = ~w12 & ~w14 & ~w16 & ~w24 & ~w38;

    // AH
    assign w111 = ~(w30 | w34 | w52 | w58 | w64);

    // BC
    assign w120 = ~(w28 | w32 | w62);

    // BA
    assign w127 = ~(w28 | w30 | w32 | w34 | w36 | w48 | ~w68);

    // BE
    assign w137 = ~(w44 | w50 | w60);

    // BB
    assign w144 = ~(w26 | w40 | w46 | w50);

    // AB
    assign w152 = ~(w26 | w40 | w46);

    // BH
    assign w160 = ~(w10 | w34);

    // AG
    assign w167 = ~w2 & ~w6;
    assign w168 = ~w167;

    // CA
    assign w174 = ~(w20 | w22 | w50);

    // BG
    assign w181 = ~(w20 | w44 | w60);

    // AC
    assign w189 = ~(w54 | w60);

    // AE
    assign w202 = w4 | w8 | w66 | w102;

    // BD
    assign w212 = ~(w34 | w52 | w56 | w58);

    // AA
    assign w221 = ~(w34 | w52 | w58);

    // CB
    assign w228 = ~(w18 | w26 | w40 | w42 | w46);

    // BF
    assign w238 = ~(w18 | w40);

    // AF
    assign w304 = ~w202;
endmodule
