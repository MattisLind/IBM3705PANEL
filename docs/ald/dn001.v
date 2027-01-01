// 3705-II Volume III, page 72. M bus, OP and SDR.
module dn001 (
    input wire w2, w12, w22, w32, w42, w52, w62, w72, w82,
    output wire w145, w152, w304, w305, w306, w313, w314, w315, w322, w323,
    output wire w329, w330, w336, w337, w343, w344
);
    wire w102, w109, w130, w202, w209, w230;
    assign w145 = ~w42;
    assign w152 = ~w32;
    assign w102 = ~w2 & ~w52;
    assign w202 = w102 | w82;
    ald_polarity_hold hold_304 (w22, ~w202, w304);
    assign w305 = ~w304;
    ald_polarity_hold hold_322 (w12, ~w202, w322);
    assign w323 = ~w322;
    assign w306 = ~w304;
    assign w109 = ~w2 & ~w42;
    assign w209 = w109 | w72;
    ald_polarity_hold hold_313 (w22, ~w209, w313);
    assign w314 = ~w313;
    ald_polarity_hold hold_329 (w12, ~w209, w329);
    assign w330 = ~w329;
    assign w315 = ~w313;
    assign w130 = ~w2 & ~w32;
    assign w230 = w130 | w62;
    ald_polarity_hold hold_343 (w22, ~w230, w343);
    assign w344 = ~w343;
    ald_polarity_hold hold_336 (w12, ~w230, w336);
    assign w337 = ~w336;
endmodule
