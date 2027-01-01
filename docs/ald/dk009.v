// 3705-II Volume III, page 46. ALU carry and sum.
module dk009 (
    input wire w2, w12, w22, w32, w42, w52, w62, w72,
    output wire w117, w124, w217, w304, w311
);
    wire w102, w109, w202;
    assign w102 = ~(w52 ^ w72);
    assign w109 = ~(w62 ^ w72);
    assign w124 = (w62 & w72) | (w62 & w42) | (w72 & w42);
    assign w217 = (w22 & ~w109) | (w12 & ~w42 & ~w72) | (w2 & w42 & w72);
    assign w117 = (w52 & w72) | (w52 & w32) | (w72 & w32);
    assign w202 = (w22 & ~w102) | (w12 & ~w32 & ~w72) | (w2 & w32 & w72);
    assign w304 = ~(w32 ^ w202);
    assign w311 = ~(w42 ^ w217);
endmodule
