// 3705-II Volume IIa, page 6. Normal ROS bank selection and DOTs.
module cw011 (
    input wire w2, w6, w10, w14, w18, w22, w26, w30, w34, w38,
    input wire w42, w46, w50, w54, w58, w62, w66, w70, w74, w78, w82,
    output wire w146, w153, w160, w167, w174, w181, w188, w204, w212, w215, w225, w232, w240
);
    wire w117 = ~(~w2 & ~w6);
    assign w204 = ~w6 & w74;
    assign w232 = ~w117 & ~w78 & ~w82;
    assign w225 = ~w117 & ~w78 & w82;
    assign w212 = ~w117 & w78 & ~w82;
    assign w215 = ~w117 & w78 & w82;
    assign w240 = w10 | w42;
    assign w181 = w18 | w46;
    assign w174 = w22 | w50;
    assign w146 = w38 | w54;
    assign w188 = w14 | w58;
    assign w160 = w30 | w62;
    assign w153 = w34 | w66;
    assign w167 = w26 | w70;
endmodule
