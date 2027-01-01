// 3705-II Volume II, page 100. Cycle timing and compare force.
module cs006 (
    input wire w2, w8, w14, w20, w26, w32, w38, w44,
    input wire w50, w56, w62, w68, w74, w80, w86,
    output wire w124, w131, w138, w146, w156, w163, w169, w175,
    output wire w181, w187, w204, w216, w231, w241, w247, w253,
    output wire w259, w265, w271, w277
);
    wire w102 = (~w74 & ~w38) | (~w68 & ~w38);
    assign w124 = ~(~w8 & ~w50);
    assign w131 = ~(~w8 & ~w38);
    assign w138 = ~(~w8 & ~w32);
    assign w146 = ~w32 | ~w38 | ~w44 | ~w50 | ~w56;
    assign w156 = ~(~w32 | ~w38 | ~w44);
    assign w163 = ~(~w26 & ~w50);
    assign w169 = ~w26 & ~w44;
    assign w175 = ~(~w26 & ~w38);
    assign w181 = ~(~w26 & ~w32);
    assign w187 = ~(~w20 & ~w50);
    assign w204 = ~(~w102 & ~w2 & ~w86 & ~w156);
    assign w216 = ~w102 & ~w2 & ~w80 & (w38 | w62) & ~w156;
    assign w231 = ~w102 & ~w2 & ~w156;
    assign w241 = ~(~w20 & ~w44);
    assign w247 = ~(~w20 & ~w38);
    assign w253 = ~(~w20 & ~w32);
    assign w259 = ~(~w14 & ~w50);
    assign w265 = ~(~w14 & ~w44);
    assign w271 = ~(~w14 & ~w38);
    assign w277 = ~w14 & ~w56;
endmodule
