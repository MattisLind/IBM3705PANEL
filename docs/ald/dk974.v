// 3705-II Volume III, page 48. Z register, bus and zero detect.
module dk974 (
    input wire w2, w6, w10, w14, w18, w22, w26, w30, w34, w38,
    input wire w42, w46, w50, w54, w58, w62, w66, w70, w74, w78,
    input wire w82, w86,
    output wire w121, w128, w137, w212, w213, w218, w219, w304
);
    wire w113;
    assign w113 = ~(~w74 & ~w86);
    assign w121 = ~w2;
    assign w128 = ~^{w54, w58, w62, w78};
    assign w137 = ^{~w18, ~w22, w26, ~w82};
    assign w304 = ~(w212 & w218 & ~w113);
    ald_polarity_hold hold_212 (w6, w66 ? (w70 ? w34 : w38) : (w70 ? w30 : w10), w212);
    assign w213 = w212;
    ald_polarity_hold hold_218 (w6, w66 ? (w70 ? w46 : w50) : (w70 ? w42 : w14), w218);
    assign w219 = w218;
endmodule
