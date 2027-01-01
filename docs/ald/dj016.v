// 3705-II Volume III, page 41. Parity prediction and add check.
module dj016 (
    input wire w2, w6, w10, w14, w18, w22, w26, w30, w34, w38,
    input wire w42, w46, w50, w54, w58, w62, w66, w70, w74, w78,
    input wire w82,
    output wire w126, w135, w144, w204, w222
);
    wire w102, w110, w116;
    assign w102 = (~w30 & ~w78) | (~w26 & ~w82);
    assign w110 = ~w42 & ~w50;
    assign w116 = ~w58 & ~w82 & (w46 | w50);
    assign w126 = ~(~w2 | (~w58 & ~w78));
    assign w135 = ~^{w10, w14, w18, w22};
    assign w144 = ^{w6, w62, w66, ~w70};
    assign w204 = (~^{~w50, ~w54}) | (~^{w74, w102}) | (~^{~w42, ~w46, ~w54}) | (^{~w34, ~w38, w110});
    assign w222 = ^{w10, ~w38, ~w46, ~w54, w116};
endmodule
