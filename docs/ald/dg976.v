// 3705-II Volume III, page 21. ALU and Z bus check.
module dg976 (
    input wire w2, w5, w8, w11, w14, w17, w20, w23, w26, w29,
    input wire w32, w35, w38, w41, w44, w47, w50, w53, w56, w59,
    input wire w62, w65, w68, w71, w74, w77, w80, w83, w86, w89,
    output wire w146, w153, w218, w238, w239, w403
);
    wire w102, w109, w119, w125, w130, w202, w230, w302, w316;
    assign w102 = w68 | w86;
    assign w109 = ~^{~w41, ~w44, ~w56, ~w59, ~w62, ~w77, ~w80, ~w83};
    assign w119 = ~w35 & ~w38 & ~w74;
    assign w125 = ~w14 ^ w50;
    assign w130 = (~w11 & ~w17) | (~w20 & ~w74) | (~w23 & ~w71);
    assign w146 = ~(w2 | ~w5);
    assign w153 = ~(~w5 | (~w38 & ~w71));
    assign w202 = ~(w102 | (~^{~w32, ~w35}) | (~^{~w26, ~w29, ~w35}));
    assign w218 = ^{~w29, ~w35, ~w65, w119};
    assign w230 = ~(w53 ^ w130);
    assign w238 = ~(w8 ^ w109);
    assign w239 = w238;
    assign w302 = ~w38 & ~w202;
    assign w316 = ~((w2 & ~w125) | (~w5 & ~w89) | (~w2 & w5 & ~w218));
    assign w403 = w47 | w230 | w302 | (w109 ^ ~w316);
endmodule
