// Volume II p. 50. Clock, clock-step, and read/write call timing.
// The testbench supplies the 8 MHz source for OSC block AA.
module cc007 (
    input wire osc_8mhz,
    input wire w2, w12, w22, w32, w42, w52, w62,
    output wire w224, w225, w408, w410, w412, w413, w414, w415,
    output wire w513, w515, w517, w518, w519, w520, w542
);
    wire w104, w106, w116, w160, w168, w173, w174, w203, w205, w216;
    wire w222, w223, w303, w310, w314, w331, w345, w402;
    wire w431, w438, w442, w452, w503, w525, w529, w550;
    wire phase_pair, phase_pair_gated, phase_pair_shifted, step_debounce;
    reg divider, step_divider;

    assign w222 = osc_8mhz;  // AA
    assign w223 = ~osc_8mhz;
    assign w224 = osc_8mhz;
    assign w225 = ~osc_8mhz;
    assign w173 = ~w222;     // AD
    assign w174 = w222;

    always @(negedge w174 or posedge w22) // FE (NT)
        if (w22) divider <= 1'b0;
        else divider <= ~divider;
    assign w104 = divider;
    assign w106 = ~divider;

    assign w116 = ~w62; // AB
    always @(negedge w503 or negedge w62) // BB (NT)
        if (!w62) step_divider <= 1'b0;
        else step_divider <= ~step_divider;
    assign w216 = ~step_divider;

    ald_set_reset CH (w173 & w104, w22 | (w173 & w106), phase_pair);
    assign w203 = phase_pair;
    assign w205 = ~phase_pair;
    assign w303 = w2 & w222 & w203; // CD
    assign w402 = ~(w12 | w303);    // AC
    ald_set_reset AG (~w402 & ~w303, w12 & ~w402, step_debounce);
    assign w503 = ~step_debounce;

    assign w310 = (~w223 & ~w62) | (~w116 & ~w216); // BG
    assign w314 = ~w310;
    assign w525 = (~w106 & ~w62) | (~w116 & ~w410); // BN
    assign w529 = ~w525;
    ald_set_reset BA (w529 & w310, w22 | (w525 & w310), phase_pair_gated);
    ald_set_reset BE (w314 & w408, w22 | (w314 & w410), phase_pair_shifted);
    assign w408 = phase_pair_gated;
    assign w410 = ~phase_pair_gated;
    assign {w412, w413, w414, w415} = {4{w408}};
    assign w513 = phase_pair_shifted;
    assign w515 = ~phase_pair_shifted;
    assign {w517, w519, w520} = {3{w513}};
    assign w518 = w515;

    assign w160 = ~(w32 | (~w42 & ~w52));           // AF
    assign w168 = w22;                             // CB
    // BC and BD have wedges at both inputs and at the output.
    // In normal run BA follows FE. Use BA's settled T2+T3 level
    // for the FE term with the ideal oscillator (see README).
    assign w331 = w408 | w205;                     // BC, -T0
    assign w345 = w410 | w203;                     // BD, -T2
    assign w431 = ~w331 & ~w550;                   // BF
    assign w452 = w160 & ~w345;                    // CA
    // FD and FB each implement a set term OR a gated feedback term.
    // The set term dominates. Card reset removes FD's feedback via CC.
    wire precondition = ~w542 & ~w345;
    reg primed;
    always @*
        if (w168) primed = 1'b0;
        else if (precondition) primed = 1'b1;
        else if (w452) primed = 1'b0;
    assign w438 = primed;
    assign w442 = ~w438;
    assign w550 = w442 | w168;                     // CC
    wire request = ~w331 & ~w160 & ~w438;
    reg call;
    always @*
        if (w168) call = 1'b0;
        else if (request) call = 1'b1;
        else if (w431) call = 1'b0;
    assign w542 = ~call;
endmodule
