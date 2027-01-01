// 3705-II Volume III, page 12. ALU and Z bus check.
module df976 (
    input wire w2, w5, w8, w11, w14, w17, w20, w23, w26, w29,
    input wire w32, w35, w38, w41, w44, w47, w50, w53, w56, w59,
    input wire w62, w65, w68, w71, w74, w77, w80, w83,
    output wire w150, w157, w204, w238, w239, w403
);
    wire w102, w109, w116, w126, w137, w223, w230, w303;
    assign w102 = ~w35 & ~w38 & ~w83;
    assign w109 = ~w14 ^ w50;
    assign w116 = ~^{~w41, ~w44, ~w53, ~w56, ~w59, ~w62, ~w65, ~w68};
    assign w126 = ~(w74 | (~^{~w32, ~w35}) | (~^{~w26, ~w29, ~w35}));
    assign w137 = (~w11 & ~w17) | (~w20 & ~w83) | (~w23 & ~w80);
    assign w150 = ~(w5 | ~w17);
    assign w157 = ~(~w17 | (~w38 & ~w80));
    assign w204 = ~^{w2, ~w29, ~w35, w102};
    assign w223 = ~w38 & ~w126;
    assign w230 = ~(w77 ^ w137);
    assign w238 = ~(w8 ^ w116);
    assign w239 = w238;
    assign w303 = ~((w5 & ~w109) | (~w17 & ~w71) | (~w5 & w17 & ~w204));
    assign w403 = w47 | w230 | w223 | (w116 ^ ~w303);
endmodule
