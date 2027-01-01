// 3705-II Volume II, page 83. Adapter interface controls.
module cq001 (
    input wire w2, w5, w8, w11, w14, w17, w20, w23, w26, w29, w32, w35, w38, w41, w44,
    input wire w47, w50, w53, w56, w59, w62, w65, w68, w71, w74, w77, w80, w83, w86,
    output wire w119, w133, w167, w176, w186, w188, w204, w238, w247, w254,
    output wire w261, w263, w304, w311, w317, w318
);
    wire w102 = (~w59 & ~w26) | (~w29 & ~w77);
    wire w120, w140;
    ald_polarity_hold BC (w68, w5, w120);
    assign w119 = ~w120;
    ald_polarity_hold byte1 (w68, ~w8, w133);
    ald_polarity_hold BB (w68, w86, w140);
    wire w124 = ~(~w47 | ~w80 | w86);
    wire w149 = ~((~w62 & ~w32) | (~w74 & ~w35));
    wire w216 = (~w119 & ~w124) | (~w133 & ~w124);
    assign w167 = ~w2 & ~w23 & ~w41 & ~w50 & ~w56;
    assign w176 = ~w71 & (~w14 | ~w17 | ~w20);
    assign w186 = ~w23 & ~w50 & ~w62 & ~w65;
    assign w188 = ~w186;
    assign w204 = ~w102;
    assign w238 = ~(w140 | (w120 ^ ~w133));
    assign w247 = ~(~w149 & ~w14);
    assign w254 = ~(~w149 & ~w11);
    assign w261 = ~w149 & (~w14 | ~w17 | ~w20);
    assign w263 = ~w261;
    assign w304 = ~w44 & ~w204;
    assign w311 = ~(~w38 & ~w204);
    assign w318 = w216 | w53 | w83 | w86;
    assign w317 = ~w318;
endmodule
