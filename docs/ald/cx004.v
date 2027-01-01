// 3705-II Volume IIa, page 109. Scanner priority register selection.
module cx004 (
    input wire w2, w7, w12, w17, w22, w27, w32, w37,
    input wire w42, w47, w52, w57, w62, w67, w72, w77,
    input wire w82, w87,
    output wire w304, w305, w360, w361, w370, w371, w380, w381
);
    wire w104, w110, w117, w124, w132, w138, w145, w152;
    ald_polarity_hold AA (w87, ~w2, w104);
    ald_polarity_hold AB (w87, ~w7, w110);
    ald_polarity_hold AC (w87, ~w12, w117);
    ald_polarity_hold AD (w87, ~w17, w124);
    ald_polarity_hold AE (w87, ~w22, w132);
    ald_polarity_hold AF (w87, ~w27, w138);
    ald_polarity_hold AG (w87, ~w32, w145);
    ald_polarity_hold AH (w87, ~w37, w152);
    wire w202 = (~w67 & ~w104) | (~w62 & ~w110) | (~w82 & ~w117) | (~w77 & ~w124);
    wire w230 = (~w67 & ~w132) | (~w62 & ~w138) | (~w82 & ~w145) | (~w77 & ~w152);
    assign w305 = w57 | (~w72 & w202 & w230);
    assign w304 = ~w305;
    assign w361 = w52 | (~w72 & w202 & ~w230);
    assign w360 = ~w361;
    assign w371 = w47 | (~w72 & ~w202 & w230);
    assign w370 = ~w371;
    assign w381 = w42 | (~w72 & ~w202 & ~w230);
    assign w380 = ~w381;
endmodule
