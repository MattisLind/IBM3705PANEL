// 3705-II Volume III, page 80. SDR and shift right to A bus.
module dp994 (
    input wire w2, w8, w14, w20, w26, w32, w38, w44, w50, w56,
    input wire w62, w68, w74, w80, w86,
    output wire w116, w123, w131, w139, w149, w156, w163, w170, w177, w184,
    output wire w202, w212
);
    wire w103, w109;
    assign w103 = ~^{w32, w38, ~w62};
    assign w109 = ~(w2 | w80);
    assign w116 = ~w2 & ~w32;
    assign w123 = (~w2 & ~w38) | (~w20 & ~w32);
    assign w131 = (~w2 & ~w56) | (~w20 & ~w38);
    assign w139 = (~w20 & ~w56) | (~w2 & ~w74);
    assign w149 = ~w14 & ~w68;
    assign w156 = ~w14 & ~w50;
    assign w163 = ~w14 & ~w44;
    assign w170 = ~w20 & ~w86;
    assign w177 = ~w20 & ~w50;
    assign w184 = ~w20 & ~w44;
    assign w202 = (~w20 & ~w103) | (~w8 & ~w109);
    assign w212 = ~w20 & ~w26;
endmodule
