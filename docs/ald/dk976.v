// 3705-II Volume III, page 50. ALU and Z bus check.
module dk976 (
    input wire w2, w5, w8, w11, w14, w17, w20, w23, w26, w29,
    input wire w32, w35, w38, w41, w44, w47, w50, w53, w56, w59,
    input wire w62, w65, w68, w71, w74, w77, w80, w83, w86, w89,
    output wire w143, w153, w217, w245, w246, w404
);
    wire w102, w109, w119, w125, w130, w202, w230, w302, w316;
    assign w102 = w71 | w89;
    assign w109 = ~^{~w44, ~w47, ~w59, ~w62, ~w65, ~w80, ~w83, ~w86};
    assign w119 = ~w38 & ~w41 & ~w77;
    assign w125 = ~w17 ^ w53;
    assign w130 = (~w11 & ~w20) | (~w23 & ~w77) | (~w26 & ~w74);
    assign w143 = ~(w2 | ~w5);
    assign w153 = ~(~w5 | (~w41 & ~w74));
    assign w202 = ~(w102 | (~^{~w35, ~w38}) | (~^{~w29, ~w32, ~w38}));
    assign w217 = ^{~w32, ~w38, ~w68, w119};
    assign w230 = ~(w56 ^ w130);
    assign w245 = ~(w8 ^ w109);
    assign w246 = w245;
    assign w302 = ~w41 & ~w202;
    assign w316 = ~((w2 & ~w125) | (~w5 & ~w14) | (~w2 & w5 & ~w217));
    assign w404 = w50 | w230 | w302 | (w109 ^ ~w316);
endmodule
