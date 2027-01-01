// Volume II p. 44. ABCD counter. Ports are physical sheet-wire levels.
module cc001 #(parameter RING_SEED = 1'bx) (
    input wire w2, w12, w22, w32, w42,
    output wire w104, w105, w106, w113, w114, w120, w121,
    output wire w204, w206, w213, w215, w222, w223, w311,
    output wire w318, w319, w404, w405, w411, w412, w518,
    output wire w528, w535, w536, w537, w544, w551
);
    wire w126, w205, w214, w304, w416, w506, b_time, f_time;

    ald_polarity_hold #(.INITIAL_VALUE(RING_SEED)) AC (w22, ~w12, w104);
    assign w105 = ~w104;
    assign w106 = ~w104;
    ald_polarity_hold #(.INITIAL_VALUE(RING_SEED)) AE (w22, ~w506, b_time);
    assign w113 = ~b_time;
    assign w114 = ~b_time;
    ald_polarity_hold #(.INITIAL_VALUE(RING_SEED)) AG (w22, ~w518, w120);
    assign w121 = ~w120;
    assign w126 = ~w2; // AA

    ald_polarity_hold #(.INITIAL_VALUE(RING_SEED)) BA (w32, ~w106, w204);
    assign w205 = ~w204;
    assign w206 = ~w204;
    ald_polarity_hold #(.INITIAL_VALUE(RING_SEED)) BC (w32, ~w113, w213);
    assign w214 = ~w213;
    assign w215 = ~w213;
    ald_polarity_hold #(.INITIAL_VALUE(RING_SEED)) BE (w32, w120, w222);
    assign w223 = ~w222;

    ald_polarity_hold #(.INITIAL_VALUE(RING_SEED)) AD (w22, w204, w304);
    ald_polarity_hold #(.INITIAL_VALUE(RING_SEED)) AF (w22, w213, f_time);
    assign w311 = ~f_time; // AF output wedge, negative F to CC007
    ald_polarity_hold #(.INITIAL_VALUE(RING_SEED)) AH (w22, w222, w318);
    assign w319 = ~w318;

    ald_polarity_hold #(.INITIAL_VALUE(RING_SEED)) BB (w32, w304, w404);
    assign w405 = ~w404;
    ald_polarity_hold #(.INITIAL_VALUE(RING_SEED)) BD (w32, ~w311, w411);
    assign w412 = ~w411;
    assign w416 = ~((~w113 | w318) | (~w2 & ~w311)); // CA

    assign w506 = ~((~w405 & ~w2) | (~w205 & ~w126)); // CN
    assign w518 = ~((~w2 & ~w412) | (~w126 & ~w214)); // BJ
    assign w528 = ~w42 & ~w416; // BH
    ald_polarity_hold #(.INITIAL_VALUE(RING_SEED)) BF (w32, w318, w535);
    assign w536 = ~w535;
    assign w537 = ~w535;
    assign w544 = ~(~w311 | w213 | w411); // BG
    assign w551 = w506; // AB, wedges at both terminals
endmodule
