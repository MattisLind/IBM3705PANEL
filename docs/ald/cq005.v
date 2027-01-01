// 3705-II Volume II, page 86. I/O register selection 76–7F.
module cq005 (
    input wire w2, w8, w14, w20, w26, w32, w38, w44, w50, w56, w62, w68, w74, w80,
    output wire w104, w145, w153, w161, w169, w177, w185, w203, w210, w216, w224, w231, w238, w246, w254
);
    assign w104 = ~(~w56 & ~w62 & ~w80);
    wire w138 = ~w80;
    wire read_high = ~w56 & ~w74 & w138;
    wire read_low = ~w56 & ~w68 & w80;
    wire write_high = ~w2 & ~w104;
    assign w145 = ~(~w20 & read_high);
    assign w153 = ~(~w8 & read_high);
    assign w161 = ~(~w8 & read_low);
    assign w169 = ~(~w50 & read_high);
    assign w177 = ~(~w50 & read_low);
    assign w185 = ~(~w44 & read_high);
    assign w203 = ~(~w8 & write_high);
    assign w210 = ~(~w50 & write_high);
    assign w216 = ~w32 & write_high;
    assign w224 = ~(~w20 & write_high);
    assign w231 = ~(~w14 & write_high);
    assign w238 = ~(~w38 & read_high);
    assign w246 = ~(~w32 & read_high);
    assign w254 = ~w26 & read_high;
endmodule
