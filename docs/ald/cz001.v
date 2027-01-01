// 3705-II Volume IIa, page 117. Zero condition.
module cz001 (
    input wire w2, w6, w10, w14, w18, w22, w26, w30, w34, w38,
    input wire w42, w46, w50, w54, w58, w62, w66, w70, w74,
    output wire w103, w117, w145, w152, w159, w166, w173, w206, w303, w304
);
    assign w103 = ~w70;
    wire w109 = ~(w18 | w42);
    assign w117 = ~(~w46 & ~w50 & ~w54);
    wire w123 = ~(~w2 | w30);
    wire w130 = w74 & (w34 ^ w38);
    wire w137 = w58 & (~w62 ^ ~w66);
    assign w145 = ~w2;
    assign w152 = ~w74;
    assign w159 = ~w66;
    assign w166 = ~w62;
    assign w173 = ~w58;
    assign w206 = ~((~w54 & ~w50) | (~w50 & ~w10 & ~w103));
    assign w304 = (~w206 & ~w109) | (~w26 & ~w117) | (~w22 & ~w117) |
                  (~w2 & ~w54 & ~w70) | (~w50 & w70 & ~w123) |
                  (~w14 & ~w54 & ~w70 & ~w130) |
                  (~w206 & ~w14 & w70 & ~w130) |
                  (~w6 & ~w54 & ~w70 & ~w137) |
                  (~w206 & ~w6 & w70 & ~w137);
    assign w303 = ~w304;
endmodule
