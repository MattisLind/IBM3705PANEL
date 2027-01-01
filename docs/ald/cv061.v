// 3705-II Volume II, page 121. Storage protection and check latch.
module cv061 (
    input wire w2, w5, w8, w11, w14, w17, w20, w23, w26, w29, w32, w35, w38,
    input wire w41, w44, w47, w50, w53, w56, w59, w62, w65, w68, w71, w74, w77,
    output wire w167, w174, w181, w346, w360, w404, w504, w512, w532, w539
);
    wire w103 = {w50, w53, w56} == {~w59, ~w62, ~w65};
    wire protect, write_enable, w146;
    ald_set_reset AH (w23, w35, protect);
    wire w116 = ~protect;
    wire w124 = ~w26 & ~w71;
    ald_polarity_hold mode (w23, w68, w146);
    ald_set_reset BG (w23, w35 | w44, write_enable);
    wire w152 = ~write_enable;
    ald_polarity_hold AF (w23, ~w77, w167);
    ald_polarity_hold AE (w23, ~w74, w174);
    ald_polarity_hold AD (w23, ~w71, w181);
    wire w203 = w14 | w103;
    wire w244 = ~w8 & ~w146 & ~w152;
    wire w305 = w20 | w203 | w116 | (~w59 & ~w62 & ~w65) | (~w50 & ~w53 & ~w56);
    wire w320 = w203 | w116;
    assign w346 = ~w38 & w244;
    assign w360 = ~(~w41 & w244);
    assign w404 = (~w47 & ~w305) | (~w2 & ~w47 & ~w320) |
                  (~w5 & ~w11 & ~w47 & ~w320);
    wire w405 = ~w404;
    assign w504 = ~(~w8 & ~w17 & ~w405);
    wire w423;
    assign w423 = ~((~w504 & ~w8) | (~w124 & ~w35 & ~w423));
    assign w512 = ~w423 & ~w32;
    assign w532 = ~w423 & ~w29;
    assign w539 = ~w423;
endmodule
