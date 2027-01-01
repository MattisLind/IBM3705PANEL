// 3705-II Volume II, page 116. One-hot protection key address.
module cv011 (
    input wire w2, w8, w14, w20, w26, w32, w38, w44, w50, w56, w62, w68, w74, w80,
    output wire w203, w217, w231, w244, w257
);
    wire w102 = ~(~w38 & ~w56 & ~w68);
    wire w116 = ~(~w38 & ~w50 & ~w62);
    wire w131 = ~(~w44 & ~w50 & ~w62);
    wire w137 = ~(~w38 & ~w50 & ~w68);
    wire w144 = ~(~w38 & ~w56 & ~w62);
    assign w203 = (~w74 & ~w102) | (~w80 & w2);
    assign w217 = (~w74 & ~w116) | (~w80 & w14 & ~w32);
    assign w231 = (~w74 & ~w131) | (~w80 & ~w8);
    assign w244 = (~w74 & ~w137) | (~w80 & ~w20);
    assign w257 = (~w74 & ~w144) | (~w80 & ~w26);
endmodule
