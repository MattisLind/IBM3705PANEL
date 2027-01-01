// 3705-II Volume III, page 81. M bus, OP and SDR.
module dq001 (
    input wire w2, w11, w20, w29, w38, w47, w56, w65, w74, w83,
    output wire w146, w152, w159, w304, w305, w306, w313, w314, w315, w322,
    output wire w323, w329, w330, w336, w337, w343, w344
);
    wire w102, w109, w130, w202, w209, w230;
    assign w146 = ~w56;
    assign w152 = ~w29;
    assign w159 = ~w38;
    assign w102 = ~w2 & ~w47;
    assign w202 = w102 | w83;
    ald_polarity_hold hold_304 (w20, ~w202, w304);
    assign w305 = ~w304;
    ald_polarity_hold hold_322 (w11, ~w202, w322);
    assign w323 = ~w322;
    assign w306 = ~w304;
    assign w109 = ~w2 & ~w38;
    assign w209 = w109 | w74;
    ald_polarity_hold hold_313 (w20, ~w209, w313);
    assign w314 = ~w313;
    ald_polarity_hold hold_329 (w11, ~w209, w329);
    assign w330 = ~w329;
    assign w315 = ~w313;
    assign w130 = ~w2 & ~w29;
    assign w230 = w130 | w65;
    ald_polarity_hold hold_343 (w20, ~w230, w343);
    assign w344 = ~w343;
    ald_polarity_hold hold_336 (w11, ~w230, w336);
    assign w337 = ~w336;
endmodule
