// 3705-II Volume II, PDF page 69. Local store register selection.
module cl002 (
    input wire w2, w6, w10, w14, w18, w22, w26, w30,
    input wire w34, w38, w42, w46, w50, w54, w58, w62,
    input wire w66, w70, w74, w78, w82,
    output wire w104, w135, w143, w204
);
    wire w105;
    // AA combines the R2 and E2 odd selectors with the six R1 terms.
    assign w105 = w70 | w82 | (~w10 & ~w38 & ~w42) | (~w6 & ~w34 & ~w38) |
                  (~w14 & ~w26 & ~w38) | (~w22 & ~w30 & ~w38) |
                  (~w2 & ~w38 & ~w46) | (~w18 & ~w38 & ~w50);
    assign w104 = ~w105; // AA
    assign w135 = ~(w58 | w66 | w78); // AB
    assign w143 = ~(w54 | w62 | w74); // AC
    assign w204 = ~(~w54 & ~w58 & ~w62 & ~w66 & ~w74 & ~w78 & ~w105); // AD
endmodule
