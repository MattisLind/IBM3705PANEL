// IBM 3705-II Volume II, PDF page 42. Ports use sheet-local wire numbers.
module ca003 (
    input wire w2, w4, w6, w8, w10, w12, w14,
    input wire w16, w18, w20, w22, w24, w26, w28,
    input wire w30, w32, w34, w36, w38, w40, w42,
    input wire w44, w46, w48, w50, w52, w54, w56,
    input wire w58, w60, w62,
    output wire w103, w105, w107, w109, w111, w113, w115,
    output wire w117, w204, w216, w263, w264, w305, w317,
    output wire w338
);
    wire w125, w133, w138, w150, w158, w163, w226, w238, w250;

    // BB (DCD). Input weights in descending order.
    assign w103 = !({~w2, ~w56, ~w58, ~w60} == 4'd8);
    assign w105 = !({~w2, ~w56, ~w58, ~w60} == 4'd9);
    assign w107 = !({~w2, ~w56, ~w58, ~w60} == 4'd10);
    assign w109 = !({~w2, ~w56, ~w58, ~w60} == 4'd11);
    assign w111 = !({~w2, ~w56, ~w58, ~w60} == 4'd12);
    assign w113 = !({~w2, ~w56, ~w58, ~w60} == 4'd13);
    assign w115 = !({~w2, ~w56, ~w58, ~w60} == 4'd14);
    assign w117 = !({~w2, ~w56, ~w58, ~w60} == 4'd15);

    // DK
    assign w125 = ~((~w40 & ~w4) | (~w42 & ~w54));

    // AA
    assign w133 = ~w46;

    // AG
    assign w138 = (~w14 & ~w40) & (w4 ^ w48);

    // DG
    assign w150 = ~((~w40 & ~w54) | (~w42 & ~w4));

    // AB
    assign w158 = ~w52;

    // AL
    assign w163 = (~w32 & ~w12) | (~w38 & ~w16);

    // AC
    assign w204 = (~w6 & ~w26 & ~w30) | (~w111 & ~w6 & ~w44);

    // AE
    assign w216 = (~w6 & ~w28 & ~w30) | (~w113 & ~w6 & ~w44);

    // EL
    assign w226 = (~w125 & ~w18) | (~w34 & ~w52 & ~w12);

    // EM
    assign w238 = (~w133 & ~w20) | (~w12 & ~w30);

    // EH
    assign w250 = (~w150 & ~w18) | (~w34 & ~w158 & ~w12);

    // AD
    assign w264 = w163 | (~w10 & ~w24) | (~w6 & ~w36 & ~w62) | (~w6 & ~w8 & ~w30 & ~w50) | (~w6 & ~w44 & w56 & ~w58);
    assign w263 = ~w264;

    // AF
    ald_polarity_hold AF (w22, w204, w305);

    // BA
    ald_polarity_hold BA (w22, ~(w226 | w238 | w138), w317);

    // AH
    ald_polarity_hold AH (w22, ~(w250 | w138), w338);
endmodule
