// 3705-II Volume III, page 31. Parity prediction and add check.
module dh016 (
    input wire w2, w6, w10, w14, w18, w22, w26, w30, w34, w38,
    input wire w42, w46, w50, w54, w58, w62, w66, w70, w74, w78,
    input wire w82, w86,
    output wire w125, w134, w143, w204, w214
);
    wire w102, w110, w118;
    assign w102 = ~w50 & ~w86 & (w38 | w42);
    assign w110 = (~w22 & ~w82) | (~w18 & ~w86);
    assign w118 = ~w34 & ~w42;
    assign w125 = ^{w54, w58, w62, ~w74};
    assign w134 = ~(~w2 | (~w50 & ~w82));
    assign w143 = ~^{w6, w10, w14, w78};
    assign w204 = ~^{~w30, ~w38, ~w46, ~w70, w102};
    assign w214 = (~^{~w42, ~w46}) | (~^{w66, w110}) | (~^{~w34, ~w38, ~w46}) | (^{~w26, ~w30, w118});
endmodule
