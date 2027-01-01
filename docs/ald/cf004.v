// 3705-II Volume II, PDF page 59. Constant byte selection, address constants and shifts.
module cf004 (
    input wire w2, w9, w16, w23, w30, w37, w44, w51,
    input wire w58, w65, w72, w79, w86,
    output wire w105, w109, w115, w121, w122, w131, w141, w147,
    output wire w154, w160, w166, w167, w204, w214
);
    wire w111;
    // AC decodes weights 2 and 1. Output 3 also feeds BA internally.
    assign w105 = ~w58 & w79; // AC
    assign w109 = ~w105; // AC
    assign w111 = ~w58 & ~w79; // AC
    assign w115 = ~w111; // AC
    assign w121 = ~w9 & ~w65 & (w16 | w30); // AG
    assign w122 = ~w121; // AG
    assign w131 = ~w9 & ~w65 & (w23 | w30); // AH
    assign w141 = ~(~w44 & ~w72); // AD
    assign w147 = ~w79; // AA
    assign w154 = ~(~w37 & ~w86); // AE
    assign w160 = ~w16; // AB
    assign w166 = ~w2 & ~w51 & ~w65; // AF
    assign w167 = ~w166; // AF
    assign w204 = w111 | (~w9 & w16 & ~w65); // BA
    assign w214 = w121 | w131; // BB
endmodule
