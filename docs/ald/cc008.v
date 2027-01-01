// Volume II p. 51. Instruction start, cycle steal, and stop gating.
module cc008 (
    input wire w2, w5, w8, w11, w14, w17, w20, w23, w26, w29, w32,
    input wire w35, w38, w41, w44, w47, w50, w53, w56, w59, w62,
    input wire w65, w68, w71, w74, w77, w80, w83,
    output wire w121, w130, w131, w141, w150, w156, w163, w169,
    output wire w175, w224, w232, w244, w325, w403, w404, w503
);
    wire w103, w107, w115, w137, w202, w233, w302;

    assign w103 = ~w8 | (~w107 & ~w83); // BH, I/O check feedback
    assign w107 = ~w103;
    assign w115 = ~w68 & ~w71;          // AC
    assign w202 = ~w103;                // BE
    assign w302 = w115 | w202;          // CB
    assign w121 = w65 | (~w59 & ~w62 & ~w65); // BD
    assign w131 = w11 | w20 | w29;      // BA
    assign w130 = ~w131;
    assign w137 = ~w56 | ~w53;          // BB
    assign w141 = ~w137;
    assign w150 = ~w2 & ~w47;           // AD
    assign w156 = w59 | w62 | w65;      // AB
    assign w163 = ~w5 & ~w50;           // AF
    assign w169 = ~(w35 | w44);         // BC
    assign w175 = ~(w20 | w29);         // AE
    assign w224 = ~w17 & ~w26 & ~w131;  // AA
    assign w233 = (~w137 & ~w14) | (~w23 & ~w56) | (~w32 & ~w53); // AG
    assign w232 = ~w233;
    assign w244 = ~(w35 | w44 | w131);  // BF
    assign w325 = ~(~w80 | w224 | ~w233); // BG
    assign w403 = (w62 & w80 & ~w302) & (w38 | w41 | w77); // AH
    assign w404 = ~w403;
    assign w503 = ~w74 & ~w403 & ~w121; // CA
endmodule
