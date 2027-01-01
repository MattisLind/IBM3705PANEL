// 3705-II Volume IIa, page 115. Scanner line address and parity.
module cx010 (
    input wire w2, w5, w8, w11, w14, w17, w20, w23,
    input wire w26, w29, w32, w35, w38, w41, w44, w47,
    input wire w50, w53, w56, w59, w62, w65, w68, w71,
    output wire w160, w174, w184, w239, w249, w259, w269, w279,
    output wire w286, w304, w314
);
    wire w102 = ~(w35 | (~w44 & ~w50));
    wire w109 = ~((~w38 & ~w50) | (~w44 & ~w47));
    wire w117 = ~((~w38 & ~w47) | (~w35 & ~w41 & ~w50));
    wire w126 = ~((~w44 & ~w50) | (~w35 & ~w41 & ~w47));
    wire w135 = ^{~w2, ~w5, ~w8, ~w11, ~w14, ~w17, ~w20, w23};
    wire w202 = ^{~w53, ~w56, ~w59, w65, ~w102, ~w109, ~w117, ~w126};
    assign w160 = (~w53 & ~w71) | (~w2 & ~w68);
    assign w174 = (~w8 & ~w68) | (~w56 & ~w71);
    assign w184 = w29 ^ ~w32;
    assign w239 = (~w20 & ~w68) | (~w71 & ~w126);
    assign w249 = (~w17 & ~w68) | (~w71 & ~w117);
    assign w259 = (~w11 & ~w68) | (~w71 & ~w102);
    assign w269 = (~w14 & ~w68) | (~w71 & ~w109);
    assign w279 = w29;
    assign w286 = (~w26 & ~w68) | (~w62 & ~w71);
    assign w304 = (~w68 & ~w135) | (~w71 & ~w202);
    assign w314 = (~w5 & ~w68) | (~w59 & ~w71);
endmodule
