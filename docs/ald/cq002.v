// 3705-II Volume II, page 84. Cycle steal interlock and error sampling.
module cq002 (
    input wire w2, w7, w12, w17, w22, w27, w32, w37, w42, w47, w52, w57, w62, w67, w72, w77, w82,
    output wire w106, w116, w125, w134, w143, w150, w303
);
    assign w106 = ~((~w77 & ~w37) | (~w37 & ~w82));
    ald_set_reset AD (~w2, ~w7 & ~w42, w116);
    assign w125 = ~(~w22 & ~w27 & ~w52 & w67);
    assign w134 = ~(~w32 & ~w47 & ~w62 & ~w72);
    assign w143 = ~w52 & ~w57;
    wire gate_data, bad_data;
    ald_set_reset AE (~w17 & ~w42 & w143, w12, gate_data);
    assign w150 = ~gate_data;
    ald_set_reset AF (~w106 & ~w7 & w143, ~w2, bad_data);
    wire w203 = ~bad_data;
    assign w303 = ~(~w32 & ~w47 & ~w203);
endmodule
