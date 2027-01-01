// 3705-II Volume II, page 94. Input parity and hex switch bits.
module cr008 (
    input wire w2, w9, w16, w23, w30, w37, w44, w51,
    input wire w58, w65, w72, w79,
    output wire w104, w117, w124
);
    assign w104 = ~(~w16 ^ w30 ^ w37 ^ w44 ^ w51 ^ w58 ^ w65 ^ w72 ^ w79);
    assign w117 = ~w9 & ~w23;
    assign w124 = ~w2 & ~w23;
endmodule
