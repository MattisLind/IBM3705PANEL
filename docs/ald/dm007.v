// 3705-II Volume III, page 68. Carry lookahead.
module dm007 (
    input wire w2, w12, w22, w32, w42, w52, w62,
    output wire w137, w204, w205, w230
);
    wire w102, w113, w118, w123;
    assign w113 = ~(w12 ^ w42);
    assign w118 = ~(w22 ^ w52);
    assign w123 = ~(w32 ^ w62);
    assign w102 = ~w32 & ~w62 & ~w113 & ~w118;
    assign w137 = ~(~w113 & ~w118 & ~w123);
    assign w230 = ~(w102 | (~w12 & ~w42) | (~w22 & ~w52 & ~w113));
    assign w205 = ~w230 | (~w2 & ~w113 & ~w118 & ~w123);
    assign w204 = ~w205;
endmodule
