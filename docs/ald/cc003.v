// Volume II p. 46. Instruction and cycle-steal phase gates.
module cc003 #(
    // DB THRU, note 1. Bottom input for PN 5857421.
    parameter CS2_FROM_GO = 0
) (
    input wire w2, w7, w12, w17, w22, w27, w32, w37, w42, w47,
    input wire w52, w57, w62, w67, w72, w77, w82, w87,
    output wire w110, w117, w124, w131, w137, w145, w152, w159,
    output wire w166, w173, w180, w187, w203, w209, w215, w221,
    output wire w227, w233, w239, w245
);
    wire w104 = CS2_FROM_GO ? w37 : w87;
    assign w110 = w22 | w82;  // EJ
    assign w117 = w22 | w77;  // DJ
    assign w124 = w22 | w72;  // CJ
    assign w131 = w22 | w67;  // BJ
    assign w137 = w17 | w82;  // ED
    assign w145 = w12 | w57;  // CB
    assign w152 = w12 | w52;  // BB
    assign w159 = w7 | w82;   // EH
    assign w166 = w7 | w77;   // DH
    assign w173 = w7 | w72;   // CH
    assign w180 = w7 | w67;   // BH
    assign w187 = w2 | w62;   // EC
    assign w203 = w104 | w27; // EB
    assign w209 = w2 | w52;   // BC
    assign w215 = w27 | w47;  // EL
    assign w221 = w27 | w77;  // DK
    assign w227 = w27 | w32;  // CL
    assign w233 = w27 | w72;  // CK
    assign w239 = w27 | w42;  // BL
    assign w245 = w27 | w67;  // BK
endmodule
