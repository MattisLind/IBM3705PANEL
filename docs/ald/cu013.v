// 3705-II Volume II, page 112. Input data parity and error gates.
module cu013 (
    input wire w2, w8, w14, w20, w26, w32, w38, w44,
    input wire w50, w56, w62, w68, w74, w80,
    output wire w104, w117, w125, w136, w143, w204
);
    assign w104 = ~^{~w14, w38, w44, w50, w56, w62, w68, w74, w80};
    wire w106 = w104;
    assign w117 = ~(~w2 & ~w20 & w26);
    assign w125 = ~(~w2 & w26 & (w8 ^ ~w14 ^ w32));
    assign w136 = w20;
    assign w143 = ~^{w8, ~w14, w32};
    assign w204 = ~(~w2 & w26 & ~w106);
endmodule
