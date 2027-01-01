// 3705-II Volume III, page 94. Terminations and ground ties.
module dw001 (
    output wire w402, w409, w416, w425, w432, w441,
    input wire w2, w9, w16, w23, w30, w37, w44, w51, w58, w65, w72, w79
);
    // Resistor loads have no digital fanout.
    assign w402 = 1'b0;
    assign w409 = 1'b0;
    assign w416 = 1'b0;
    assign w425 = 1'b0;
    assign w432 = 1'b0;
    assign w441 = 1'b0;
endmodule
