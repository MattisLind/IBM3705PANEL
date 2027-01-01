// 3705-II Volume III, page 34. Display registers.
module dj003 (
    input wire w2, w9, w16, w23, w30, w37, w44, w51, w58, w65,
    input wire w72, w79, w86,
    output wire w204, w210, w223, w236
);
    wire w104, w111, w118, w125, w132, w139;
    ald_polarity_hold hold_104 (w16, w86, w104);
    ald_polarity_hold hold_111 (w9, w86, w111);
    ald_polarity_hold hold_118 (w9, w79, w118);
    ald_polarity_hold hold_125 (w16, w79, w125);
    ald_polarity_hold hold_132 (w9, w72, w132);
    ald_polarity_hold hold_139 (w16, w72, w139);
    assign w204 = ~w30 & ~w104;
    assign w210 = (~w2 & ~w44) | (~w23 & ~w111) | (~w37 & ~w65);
    assign w223 = (~w37 & ~w58) | (~w23 & ~w118) | (~w30 & ~w125);
    assign w236 = (~w23 & ~w132) | (~w30 & ~w139) | (~w37 & ~w51);
endmodule
