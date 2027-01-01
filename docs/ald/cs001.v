// 3705-II Volume II, page 95. Maintenance control and LAR.
module cs001 (
    input wire w2, w9, w16, w23, w30, w37, w44, w51,
    input wire w58, w65, w72, w79,
    output wire w123, w130, w202
);
    wire w102 = ~w79;
    wire w109, w113;
    assign w109 = (~w37 & ~w2) | (~w37 & ~w113);
    assign w113 = ~w109;
    assign w123 = ~w2 & ~w23 & w37;
    assign w130 = ~w16 & ~w23 & ~w44 & ~w51 & w58 & (w65 | ~w72);
    assign w202 = (~w30 & ~w102) | (~w109 & ~w9 & ~w23);
endmodule
