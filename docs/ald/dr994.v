// 3705-II Volume III, page 88. SDR and shift right to A bus.
module dr994 (
    input wire w2, w7, w12, w17, w22, w27, w32, w37, w42, w47,
    input wire w52, w57, w62, w67, w72, w77, w82,
    output wire w104, w110, w117, w127, w134, w141, w148, w155, w163, w170,
    output wire w176, w186, w204, w211, w218
);
    assign w104 = ~w22 & ~w47;
    assign w110 = ~(w17 | w37);
    assign w117 = ~((w17 | w42) & (w27 | w37));
    assign w127 = ~w17 & ~w57;
    assign w134 = ~w17 & ~w72;
    assign w141 = ~w12 & ~w67;
    assign w148 = ~w7 & ~w52;
    assign w155 = ~w2 & (w17 | w77);
    assign w163 = ~(w27 | w42);
    assign w170 = ~w27 & ~w57;
    assign w176 = ~w27 & (~^{w37, w42, w62});
    assign w186 = ~w27 & ~w82;
    assign w204 = ~w27 & ~w52;
    assign w211 = ~w27 & ~w47;
    assign w218 = ~w27 & ~w32;
endmodule
