// 3705-II Volume III, page 74. SDR and shift right to A bus.
module dn003 (
    input wire w2, w12, w22, w32, w42, w52, w62, w72,
    output wire w104, w111, w118, w125, w132, w139, w146, w153, w160, w167
);
    assign w104 = ~w12 & ~w22;
    assign w111 = ~w2 & ~w72;
    assign w118 = ~w2 & ~w62;
    assign w125 = ~w2 & ~w52;
    assign w132 = ~w2 & ~w42;
    assign w139 = ~w2 & ~w32;
    assign w146 = ~w22 & ~w62;
    assign w153 = ~w22 & ~w52;
    assign w160 = ~w22 & ~w42;
    assign w167 = ~w22 & ~w32;
endmodule
