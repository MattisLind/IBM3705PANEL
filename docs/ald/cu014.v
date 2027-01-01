// 3705-II Volume II, page 113. Interrupts, checks and program bids.
module cu014 (
    input wire w2, w5, w8, w11, w14, w17, w20, w23,
    input wire w26, w29, w32, w35, w38, w41, w44, w47,
    input wire w50, w53, w56, w59, w62, w65, w68, w71,
    input wire w74, w77, w80, w83, w86,
    output wire w141, w155, w182, w219, w233, w245, w254, w266,
    output wire w281, w288, w305, w318, w332, w339, w353, w360,
    output wire w367, w374, w380, w382, w404
);
    wire w102, w209;
    wire w303 = ~w305;
    assign w102 = ~w303 | (~w26 & ~w209);
    assign w209 = ~w102;
    wire w116 = ~w5 | ~w41;
    wire allow_irq;
    ald_set_reset BE (w2, w50 | w68 | (~w35 & ~w71), allow_irq);
    wire w129 = ~allow_irq;
    assign w141 = w29 | w32 | w17;
    assign w155 = ~((~w47 & ~w11) | (~w8 & ~w14));
    ald_set_reset AB (~w23 & ~w56, w68 | (~w35 & ~w83), w182);
    wire w180 = ~w182;
    wire w202 = w102 | ~w41 | ~w59 | ~w65;
    ald_set_reset CA (~w116 & ~w129, w68 | w129, w219);
    wire w217 = ~w219;
    ald_set_reset AA (w141, w68 | (~w35 & ~w86), w233);
    wire w231 = ~w233;
    assign w245 = ~w141;
    ald_set_reset AC (~w155 & ~w44, w68 | (~w35 & ~w86), w254);
    wire w252 = ~w254;
    ald_set_reset AD (~w155 & ~w20, w68 | (~w35 & ~w86), w266);
    wire w264 = ~w266;
    assign w281 = ~w38 & ~w180;
    assign w288 = ~w41 & ~w380;
    ald_set_reset AH (~w26 & ~w202, w68 | (~w35 & ~w80), w305);
    assign w318 = ~w41 & ~w217;
    assign w332 = ~w53 & ~w231;
    assign w339 = ~w38 & ~w231;
    assign w353 = ~w53 & ~w252;
    assign w360 = ~w53 & ~w264;
    assign w367 = ~w38 & ~w264;
    assign w374 = ~w38 & ~w252;
    ald_set_reset PCI (~w35 & ~w74, w62 | w68 | (~w35 & ~w77), w382);
    assign w380 = ~w382;
    assign w404 = ~w41 & w305;
endmodule
