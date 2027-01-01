// 3705-II Volume II, page 91. DLC parity network.
module cr005 (
    input wire w2, w7, w12, w17, w22, w27, w32, w37,
    input wire w42, w47, w52, w57, w62, w67, w72, w77,
    output wire w104, w110, w118, w124, w131, w138, w145, w152,
    output wire w159, w166, w173, w181, w204, w212, w219, w227
);
    assign w104 = ~w17 ^ w72;
    assign w110 = ~w12 ^ w67;
    assign w118 = ~w7 ^ w62;
    assign w124 = ~(~w2 ^ w57 ^ w77);
    assign w131 = ~(w57 ^ w77);
    assign w138 = w52 ^ w72 ^ w77;
    assign w145 = ~(w52 ^ w72);
    assign w152 = w47 ^ w67 ^ w72;
    assign w159 = ~(w47 ^ w67);
    assign w166 = w42 ^ w62 ^ w67;
    assign w173 = ~(w42 ^ w62);
    assign w181 = ~(~w37 ^ w57 ^ w77);
    assign w204 = ~(~w32 ^ w52 ^ w72);
    assign w212 = ~(~w27 ^ w47 ^ w67);
    assign w219 = ~w22 ^ w42 ^ w62 ^ w77;
    assign w227 = ~w22 ^ w77;
endmodule
