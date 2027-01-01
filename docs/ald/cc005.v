// Volume II p. 48. Cycle counter continuation and error detection.
module cc005 (
    input wire w2, w5, w8, w11, w14, w17, w20, w23, w26, w29,
    input wire w32, w35, w38, w41, w44, w47, w50, w53, w56,
    input wire w59, w62, w65, w68, w71, w74, w77, w80, w83,
    output wire w111, w112, w131, w205, w213, w220, w304
);
    wire w104, w116, w123;
    wire delayed_cs2;

    // AE has wedges at both CD and the output. Wire 104 stays active low.
    ald_polarity_hold AE (w80, w32, w104);
    ald_polarity_hold AF (w80, ~w35, w111);
    assign w112 = ~w111;
    assign w116 = ~w2 & ~w11; // AA
    assign w123 = ~w2 & ~w20; // AB
    assign w131 = w5 | w8 | w14 | w17 | w23; // AC

    ald_polarity_hold AH (w83, ~w104, w205);
    ald_polarity_hold BA (w83, w111, delayed_cs2);
    assign w213 = ~delayed_cs2;

    // AG tests even parity on the phase inputs at T0.
    assign w220 = ~(~w74 & ~^{w5, w14, w23, ~w26, w116, w123});
    // AD samples cycle-counter parity at BX.T3.
    assign w304 = ~(~w29 & ~w77 &
                    ^{~w38, ~w41, w44, w47, ~w50, ~w53, ~w56,
                      ~w59, ~w62, ~w65, ~w68, ~w71, ~w104,
                      w111, w205, ~w213});
endmodule
