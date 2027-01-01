// 3705-II Volume II, page 96. Address checks and SDR byte conditions.
module cs002 (
    input wire w2, w5, w8, w11, w14, w17, w20, w23,
    input wire w26, w29, w32, w35, w38, w41, w44, w47,
    input wire w50, w53, w56, w59, w62, w65, w68, w71,
    input wire w74, w77, w80, w83, w86, w89,
    output wire w157, w166, w172, w203, w305, w356, w453, w504,
    output wire w545
);
    wire w102 = ~(~w47 & w80);
    wire w110 = ~w8;
    wire w117 = ~w2;
    wire w124 = ~w71 | ~w77;
    wire w137 = (~w44 & ~w56) | (~w53 & ~w32);
    wire w150 = ~(~w53 & ~w89);
    wire w152 = ~(~w53 & w89);
    assign w157 = w41 | w38 | w74;
    assign w166 = ~w77;
    assign w172 = ~w17;
    wire w207 = ~w203;
    assign w203 = (~w102 & ~w110) | (~w8 & ~w207 & ~w117);
    wire w238 = (~w152 & ~w20) | (~w23 & ~w150);
    wire w252 = w35 | w83 | w86 | ~w157;
    assign w305 = ~(w203 | w83 | (~w29 & ~w68) | (~w17 & ~w53) |
                    (~w26 & ~w62) | (~w2 & ~w5) | (~w65 & ~w71) | (~w65 & ~w77));
    wire w352 = (~w252 & ~w110) | (~w8 & ~w356);
    assign w356 = ~w352;
    wire w404 = w137 | w50 | ~w305 | (~w124 & ~w59);
    assign w453 = ~w352 & ~w11;
    assign w504 = ~(w238 | w404);
    assign w545 = ~(w404 | (~w14 & ~w62) | (~w20 & ~w150) | (~w23 & ~w152));
endmodule
