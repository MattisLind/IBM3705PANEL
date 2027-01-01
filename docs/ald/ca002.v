// IBM 3705-II Volume II, PDF page 41. Ports use sheet-local wire numbers.
module ca002 (
    input wire w2, w4, w6, w8, w10, w12, w14,
    input wire w16, w18, w20, w22, w24, w26, w28,
    input wire w30, w32, w34, w36, w38, w40, w42,
    input wire w44, w46, w48, w50, w52, w54, w56,
    input wire w58, w60, w62,
    output wire w160, w167, w223, w235, w247, w259, w304,
    output wire w305
);
    wire w102, w109, w116, w128, w133, w138, w145, w202;

    // AB
    assign w102 = ~w52;

    // AA
    assign w109 = ~(~w22 | w50);

    // BB
    assign w116 = (~w6 & ~w24) | ~w12;

    // AC
    assign w128 = w10;

    // AF
    assign w133 = ~(~w4 & ~w10);

    // BC
    assign w138 = ~(~w10 & ~w32 & ~w58 & ~w60);

    // AH
    assign w145 = ~(~w4 & ~w10 & ~w36);

    // AG
    assign w160 = ~w4 & ~w10 & ~w42;

    // AD
    assign w167 = ~w58;

    // BA
    assign w202 = (~w18 & ~w102) | (~w20 & ~w109);

    // BJ
    assign w223 = (~w34 & ~w8) | (~w46 & ~w56 & ~w128);

    // FL
    assign w235 = (~w46 & ~w133) | (~w8 & ~w30);

    // FJ
    assign w247 = (~w138 & ~w62) | (~w145 & ~w62);

    // FG
    assign w259 = (~w2 & ~w138) | (~w2 & ~w145);

    // AE
    assign w305 = w202 | w116 | (~w10 & ~w40) | (~w14 & ~w44) | (~w16 & ~w28) | (~w10 & ~w38) | (~w10 & ~w42 & ~w56) | (~w10 & ~w36 & ~w56) | (~w10 & ~w26 & ~w48) | (~w10 & ~w32 & ~w54);
    assign w304 = ~w305;
endmodule
