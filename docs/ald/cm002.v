// 3705-II Volume II, page 74. Address exception and memory size.
module cm002 (
    input wire w2, w7, w12, w17, w22, w27, w32, w37,
    input wire w42, w47, w52, w57, w62, w67, w72, w77,
    output wire w179, w255, w264, w273, w282, w307, w316, w324, w332
);
    // BC and BJ compare installed size with the address, MSB first.
    wire w103 = w42 ^ w32;
    wire w106 = w7 ^ w37;
    wire w109 = w12 ^ w62;
    wire w112 = w17 ^ w67;
    wire w118 = w22 ^ w72;
    wire w121 = w52 ^ w77;
    wire w203 = ~((~w32 & w42) | (~w103 & ~w7 & w37) |
                  (~w103 & ~w106 & ~w12 & w62) |
                  (~w103 & ~w106 & ~w109 & ~w17 & w67)); // AB
    wire w224 = w103 | w106 | w109 | w112; // AA
    // AC's two unconnected comparator pairs are taken as equal.
    wire w234 = ~((~w22 & w72) | (~w118 & ~w52 & w77) |
                  (~w118 & ~w121));
    assign w307 = ~(~w203 | (~w224 & ~w234)); // EH
    wire w133 = ~w57; // EB
    assign w255 = ~w133 & (~w2 | w52);
    assign w264 = ~w133 & (~w2 | w22);
    assign w273 = ~w133 & (~w2 | w17);
    assign w282 = ~w133 & (~w2 | w12);
    assign w324 = ~w133 & (~w2 | w42);
    assign w316 = ~(w133 | (w2 & ~w7));
    wire w170 = ~(~w57 | ~w47);
    assign w332 = w170;
    assign w179 = w27 | w47;
endmodule
