// 3705-II Volume III, page 57. Parity prediction and add check.
module dl006 (
    input wire w2, w6, w10, w14, w18, w22, w26, w30, w34, w38,
    input wire w42, w46, w50, w54, w58, w62, w66, w70, w74, w78,
    input wire w82, w86,
    output wire w126, w135, w144, w204, w222
);
    wire w102, w110, w116;
    assign w102 = (~w42 & ~w82) | (~w38 & ~w86);
    assign w110 = ~w54 & ~w62;
    assign w116 = ~w18 & ~w86 & (w58 | w62);
    assign w126 = ~^{w6, w10, w14, w78};
    assign w135 = ~(~w2 | (~w18 & ~w82));
    assign w144 = ^{w22, w26, w30, ~w74};
    assign w204 = (~^{~w62, ~w66}) | (~^{w34, w102}) | (~^{~w54, ~w58, ~w66}) | (^{~w46, ~w50, w110});
    assign w222 = ~^{~w50, ~w58, ~w66, ~w70, w116};
endmodule
