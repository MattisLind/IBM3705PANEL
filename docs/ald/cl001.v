// 3705-II Volume II, PDF page 68. Local store R1 preselection.
module cl001 (
    input wire w2, w8, w14, w20, w26, w32, w38, w44,
    input wire w50, w56, w62, w68, w74, w80,
    output wire w104, w132
);
    // AB and AA repeat the same six timing and instruction pairs.
    wire r1 = (~w8 & ~w50) | (~w20 & ~w38) | (~w32 & ~w44) |
              (~w2 & ~w62) | (~w26 & ~w68) | (~w14 & ~w56);
    assign w104 = r1 & ~w80; // AB
    assign w132 = r1 & ~w74; // AA
endmodule
