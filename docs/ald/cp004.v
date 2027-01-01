// 3705-II Volume II, page 79. Last program level and display.
module cp004 (
    input wire w2, w8, w14, w20, w26, w32, w38, w44, w50, w56, w62, w68, w74, w80, w86,
    output wire w154, w161, w168, w175, w204, w218, w225, w231
);
    wire sample = ~w2 & ~w8 & ~w14 & ~w20;
    wire w103, w121, w132, w143;
    ald_polarity_hold BH (sample, w50, w103);
    ald_polarity_hold BF (sample, w44, w121);
    ald_polarity_hold BD (sample, w38, w132);
    ald_polarity_hold BB (sample, w32, w143);
    wire w115 = ~(~w26 & ~w80);
    assign w204 = ~w103 & ~w115;
    assign w218 = ~w121 & ~w115;
    assign w225 = ~w132 & ~w115;
    assign w231 = ~w143 & ~w115;
    assign w154 = ~w56 & ~w86;
    assign w161 = ~w74 & ~w86;
    assign w168 = ~w68 & ~w86;
    assign w175 = ~w62 & ~w86;
endmodule
