// 3705-II Volume III, page 10. Z register, bus and zero detect.
module df974 (
    input wire w2, w6, w10, w14, w18, w22, w26, w30, w34, w38,
    input wire w42, w46, w50, w54, w58, w62, w66, w70, w74, w78,
    input wire w82,
    output wire w115, w121, w130, w212, w213, w218, w219, w304
);
    assign w115 = ~w2;
    assign w121 = ~^{~w14, ~w18, w22, ~w50};
    assign w130 = ~^{w10, w66, w70, w74};
    assign w304 = ~(~w54 & w212 & w218);
    ald_polarity_hold hold_212 (w6, w78 ? (w82 ? w30 : w34) : (w82 ? w26 : w58), w212);
    assign w213 = w212;
    ald_polarity_hold hold_218 (w6, w78 ? (w82 ? w42 : w46) : (w82 ? w38 : w62), w218);
    assign w219 = w218;
endmodule
