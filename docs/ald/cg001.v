// IBM 3705-II Volume II, PDF page 60. Gate hex switch or indata.
// Floating and unused card feeds are exposed for a model of the backplane.
module cg001 (
    input wire w2, w7, w12, w17, w22, w27, w32, w37,
    input wire w42, w47, w52, w57, w62, w67, w72, w77,
    output wire w104, w138, w145, w153, w222, w230, w237, w310, w403
);
    wire w202, w210, w304;

    assign w104 = ~w17;                           // AB
    assign w138 = ~w12;                           // AG
    assign w145 = w27 | w32;                      // AF
    assign w153 = ~w42;                           // AE
    assign w202 = w104 | ~(w72 ^ w77);            // BB
    assign w210 = w104 | ~(w57 ^ w62);            // BC
    assign w222 = ~((~w22 & ~w104) | (~w17 & ~w67)); // CK
    assign w230 = ~w7 & ~w47 & ~w104;             // AD
    assign w237 = ~w2 & ~w47 & ~w104;             // AC

    // AH wedges on both D and the output cancel.
    ald_polarity_hold AH (~w12, w202, w304);

    assign w310 = ~(w52 ^ w210);                  // AA (OE, inverted output)
    assign w403 = w37 ^ w304;                     // BA (EV, inverted output)
endmodule
