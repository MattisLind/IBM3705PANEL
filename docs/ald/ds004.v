// 3705-II Volume III, page 92. Store and sense drivers.
module ds004 (
    input wire w2, w6, w10, w14, w18, w22, w26, w30, w34, w38,
    input wire w42, w46, w50, w54, w58, w62, w66, w70, w74,
    output wire w103, w110, w117, w124, w131, w138, w145, w152, w159, w166,
    output wire w173, w180, w187, w203, w209, w215, w221, w227
);
    assign w103 = ~w34;
    assign w110 = ~w30;
    assign w117 = ~w26;
    assign w124 = ~w22;
    assign w131 = ~w18;
    assign w138 = ~w14;
    assign w145 = ~w10;
    assign w152 = ~w6;
    assign w227 = ~w38;
    assign w159 = ~w2 & ~w46;
    assign w166 = ~w2 & ~w62;
    assign w173 = ~w2 & w42;
    assign w180 = ~w2 & ~w50;
    assign w187 = ~w2 & ~w66;
    assign w203 = ~w2 & ~w54;
    assign w209 = ~w2 & ~w70;
    assign w215 = ~w2 & ~w58;
    assign w221 = ~w2 & ~w74;
endmodule
