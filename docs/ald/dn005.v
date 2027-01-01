// 3705-II Volume III, page 76. OP register indicators.
module dn005 (
    input wire w2, w7, w12, w17, w22, w27, w32, w37, w42, w47,
    input wire w52, w57, w62, w67, w72, w77, w82,
    output wire w104, w111, w118, w125, w132, w139, w146, w153, w160, w167,
    output wire w174, w181, w188, w204, w211, w218
);
    assign w104 = ~w2 & ~w82;
    assign w111 = ~w2 & ~w77;
    assign w118 = ~w2 & ~w72;
    assign w125 = ~w2 & ~w67;
    assign w132 = ~w2 & ~w62;
    assign w139 = ~w2 & ~w57;
    assign w146 = ~w2 & ~w52;
    assign w153 = ~w2 & ~w47;
    assign w160 = ~w2 & ~w42;
    assign w167 = ~w2 & ~w37;
    assign w174 = ~w2 & ~w32;
    assign w181 = ~w2 & ~w27;
    assign w188 = ~w2 & ~w22;
    assign w204 = ~w2 & ~w17;
    assign w211 = ~w2 & ~w12;
    assign w218 = ~w2 & ~w7;
endmodule
