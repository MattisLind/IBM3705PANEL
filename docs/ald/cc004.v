// Volume II p. 47. Instruction and cycle-steal cycle counter.
// The +125 ns stages are PH blocks gated by A.T2 on the drawing.
module cc004 (
    input wire w2, w11, w20, w29, w38, w47, w56, w65, w74, w83,
    output wire w103, w205, w206, w213, w239, w253, w338, w339, w348,
    output wire w409, w410, w419, w420, w431, w432, w443,
    output wire w503, w504, w515, w522, w531, w532, w538, w547
);
    wire w137, w214, w302, w307, w402, w444, w516, w547_data;

    assign w137 = ~(w2 | w444);                  // AC
    assign w239 = ~(w56 & ~w74 & ~w137);         // AG
    // AF has four wedged inputs. Remember CS1 when an instruction intervenes.
    assign w253 = ~(~w29 & ~w56 & ~w74 & ~w137);
    assign w348 = ~(w56 & w239);                 // BA
    assign w302 = ~(w516 | w205);                // AB
    assign w307 = ~(w214 | w531);                // AA
    assign w402 = ~w47 & ~w65 & ~w302;           // AE
    assign w522 = ~(~w29 & ~w47 & ~w307);        // AD
    assign w538 = ~(~w47 & w522 & ~w402);          // AH

    ald_polarity_hold BE (w11, ~w38 & ~w65 & ~w83 & ~w302, w103);
    ald_polarity_hold BC (w11, ~w29 & ~w38 & ~w83 & ~w307, w419);
    ald_polarity_hold BG (w11, w56 & w239, w338);
    ald_polarity_hold BD (w11, ~w29 & ~w47 & ~w307, w409);
    ald_polarity_hold BF (w11, ~w47 & ~w65 & ~w302, w431);
    ald_polarity_hold BZ (w11, ~w47 & w522 & ~w402, w503);
    assign w339 = ~w338;
    assign w410 = ~w409;
    assign w420 = ~w419;
    assign w432 = ~w431;
    assign w504 = ~w503;

    ald_polarity_hold CC (w20, w103, w205);
    ald_polarity_hold BH (w20, ~w504, w214);
    ald_polarity_hold CE (w20, ~w339, w444);
    ald_polarity_hold CB (w20, ~w410, w516);
    ald_polarity_hold CA (w20, w419, w531);
    ald_polarity_hold CD (w20, ~w432, w547_data);
    assign w206 = ~w205;
    assign w213 = ~w214;
    assign w443 = ~w444;
    assign w515 = ~w516;
    assign w532 = ~w531;
    assign w547 = ~w547_data;
endmodule
