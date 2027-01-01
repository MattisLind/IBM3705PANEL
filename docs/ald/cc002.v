// Volume II p. 45. Instruction and cycle-steal phase gates.
module cc002 (
    input wire w2, w10, w18, w26, w34, w42, w50, w58, w66, w74, w82,
    output wire w103, w110, w117, w124, w132, w140, w147, w153, w159
);
    assign w103 = w10 | w42;           // AD
    assign w110 = w2 | w42;            // AE
    assign w117 = w2 | w34;            // AA
    assign w124 = w26 | w34;           // AC
    assign w132 = ~w58 & w66 & ~w82;   // BA
    assign w140 = ~w58 & ~w74 & ~w82;  // AH
    assign w147 = ~w18 & ~w50;         // AG
    assign w153 = w18 | w42;           // AF
    assign w159 = w18 | w34;           // AB
endmodule
