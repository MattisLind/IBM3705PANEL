// 3705-II Volume III, page 42. Carry lookahead.
module dj017 (
    input wire w2, w12, w22, w32, w42, w52, w62,
    output wire w139, w204, w205, w232
);
    wire w102, w113, w118, w123;
    assign w113 = ~(w2 ^ w32);
    assign w118 = ~(w12 ^ w42);
    assign w123 = ~(w22 ^ w52);
    assign w102 = ~w22 & ~w52 & ~w113 & ~w118;
    assign w139 = ~(~w113 & ~w118 & ~w123);
    assign w232 = ~(w102 | (~w2 & ~w32) | (~w12 & ~w42 & ~w113));
    assign w205 = ~w232 | (~w62 & ~w113 & ~w118 & ~w123);
    assign w204 = ~w205;
endmodule
