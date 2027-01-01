// 3705-II Volume III, page 67. Parity prediction and add check.
module dm006 (
    input wire w2, w6, w10, w14, w18, w22, w26, w30, w34, w38,
    input wire w42, w46, w50, w54, w58, w62, w66, w70, w74, w78,
    input wire w82,
    output wire w125, w134, w143, w204, w214
);
    wire w102, w110, w118;
    assign w102 = ~w10 & ~w34 & (w74 | w78);
    assign w110 = (~w6 & ~w58) | (~w10 & ~w54);
    assign w118 = ~w70 & ~w78;
    assign w125 = ~(~w2 | (~w6 & ~w34));
    assign w134 = ~^{w18, w22, w26, w30};
    assign w143 = ^{w14, w38, w42, ~w46};
    assign w204 = ^{w18, ~w66, ~w74, ~w82, w102};
    assign w214 = (~^{~w78, ~w82}) | (~^{w50, w110}) | (~^{~w70, ~w74, ~w82}) | (^{~w62, ~w66, w118});
endmodule
