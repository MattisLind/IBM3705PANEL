// 3705-II Volume III, page 19. Z register, bus and zero detect.
module dg974 (
    input wire w2, w6, w10, w14, w18, w22, w26, w30, w34, w38,
    input wire w42, w46, w50, w54, w58, w62, w66, w70, w74, w78,
    input wire w82, w86,
    output wire w121, w130, w139, w212, w213, w218, w219, w304
);
    wire w113;
    assign w113 = ~(~w66 & ~w78);
    assign w121 = ~^{w46, w50, w54, w70};
    assign w130 = ^{~w10, ~w14, w18, ~w74};
    assign w139 = ~w2;
    assign w304 = ~(w212 & w218 & ~w113);
    ald_polarity_hold hold_212 (w6, w58 ? (w62 ? w26 : w30) : (w62 ? w22 : w82), w212);
    assign w213 = w212;
    ald_polarity_hold hold_218 (w6, w58 ? (w62 ? w38 : w42) : (w62 ? w34 : w86), w218);
    assign w219 = w218;
endmodule
