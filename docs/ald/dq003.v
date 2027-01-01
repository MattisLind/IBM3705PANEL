// 3705-II Volume III, page 83. SDR and shift right to A bus.
module dq003 (
    input wire w2, w12, w22, w32, w42, w52, w62, w72, w82,
    output wire w104, w111, w118, w125, w132, w139, w146, w153, w160, w167
);
    assign w104 = ~w2 & ~w42;
    assign w111 = ~w32 & ~w72;
    assign w118 = ~w32 & ~w62;
    assign w125 = ~w32 & ~w52;
    assign w132 = ~w32 & ~w42;
    assign w139 = ~w22 & ~w32;
    assign w146 = ~w12 & ~w82;
    assign w153 = ~w12 & ~w72;
    assign w160 = ~w12 & ~w62;
    assign w167 = ~w12 & ~w52;
endmodule
