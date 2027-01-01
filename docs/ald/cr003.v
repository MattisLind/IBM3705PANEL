// 3705-II Volume II, page 89. IPL and SAR parity.
module cr003 (
    input wire w2, w12, w22, w32, w42,
    output wire w104, w114
);
    assign w104 = w42 | (~w2 & ~w22 & w32);
    assign w114 = w12;
endmodule
