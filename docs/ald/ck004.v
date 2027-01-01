// IBM 3705-II Volume II, PDF page 64. Error reporting gates.
module ck004 (
    input wire w2, w12, w22, w32, w42, w52, w62, w72, w82,
    output wire w104, w111, w118, w125, w132, w139, w146,
    output wire w153, w160, w167, w174, w181, w188, w204
);
    assign w104 = ~w12 & ~w72;  // EJ
    assign w111 = ~w12 & ~w82;  // DN
    assign w118 = ~w2 & ~w72;   // EB
    assign w125 = ~w2 & ~w82;   // DA
    assign w132 = ~w62 & ~w72;  // EG
    assign w139 = ~w62 & ~w82;  // DJ
    assign w146 = ~w52 & ~w72;  // EH
    assign w153 = ~w52 & ~w82;  // DL
    assign w160 = ~w42 & ~w72;  // ED
    assign w167 = ~w42 & ~w82;  // DE
    assign w174 = ~w32 & ~w72;  // EF
    assign w181 = ~w32 & ~w82;  // DG
    assign w188 = ~w22 & ~w72;  // EC
    assign w204 = ~w22 & ~w82;  // DC
endmodule
