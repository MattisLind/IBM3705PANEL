// IBM 3705-II Volume II, PDF page 65. Error reporting gates.
module ck005 (
    input wire w2, w12, w22, w32, w42, w52, w62, w72,
    output wire w104, w111, w118, w125, w132, w139, w146
);
    assign w104 = ~w12 & ~w62;  // EC
    assign w111 = ~w2 & ~w62;   // EG
    assign w118 = ~w2 & ~w72;   // DG
    assign w125 = ~w52 & ~w72;  // DH
    assign w132 = ~w42 & ~w62;  // EH
    assign w139 = ~w32 & ~w62;  // EK
    assign w146 = ~w22 & ~w62;  // EL
endmodule
