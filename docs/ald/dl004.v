// 3705-II Volume III, page 55. Z register, bus and zero detect.
module dl004 (
    input wire w2, w7, w12, w17, w22, w27, w32, w37, w42, w47,
    input wire w52, w57, w62, w67, w72, w77,
    output wire w126, w212, w213, w215, w219, w220, w222, w237, w238, w240,
    output wire w304
);
    assign w126 = ~w2;
    assign w304 = ~(w212 & w219 & w237);
    ald_polarity_hold hold_212 (w7, w27 ? (w32 ? w42 : w47) : (w32 ? w37 : w12), w212);
    assign w213 = w212;
    assign w215 = ~w212;
    ald_polarity_hold hold_219 (w7, w27 ? (w32 ? w57 : w62) : (w32 ? w52 : w17), w219);
    assign w220 = w219;
    assign w222 = ~w219;
    ald_polarity_hold hold_237 (w7, w27 ? (w32 ? w72 : w77) : (w32 ? w67 : w22), w237);
    assign w238 = w237;
    assign w240 = ~w237;
endmodule
