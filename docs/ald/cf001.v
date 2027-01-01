// IBM 3705-II Volume II, PDF page 56. Force constants.
module cf001 (
    input wire w2, w8, w14, w20, w26, w32, w38, w44,
    input wire w50, w56, w62, w68, w74, w80,
    output wire w104, w111, w118, w125, w132, w139, w146,
    output wire w153, w160, w167, w174, w181
);
    assign w104 = w80;           // AA
    assign w111 = ~w8 & ~w74;   // BJ
    assign w118 = w2;            // AL
    assign w125 = w62 | w68;    // BM
    assign w132 = w56;           // AK
    assign w139 = ~w50 & ~w74;  // BH
    assign w146 = ~w44 & ~w74;  // BG
    assign w153 = ~w38 & ~w74;  // BF
    assign w160 = ~w32 & ~w74;  // BE
    assign w167 = ~w26 & ~w74;  // BD
    assign w174 = ~w20 & ~w74;  // BC
    assign w181 = ~w14 & ~w74;  // BB
endmodule
