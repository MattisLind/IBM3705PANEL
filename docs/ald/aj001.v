// 3705-II ALD AJ001, Volume II, PDF page 20.
// Board jumper links, closed when the corresponding control is high
module aj001 (
    input wire w2, w12, w22, w32, w42, w52, w62,
    input wire w72, mem64_or_less, flow16, type2_ca, alt_ipl, hz50, ros_escape,
    output wire w119, w127, w134, w141, w149, w156, w163,
    output wire w205, w213, w467, w474, w481
);
    // Note 2 applies to AG, BC and BG for memory sizes <= 64 K.
    // Open links are high impedance. Resolve bias at the receiver.
    wire w105 = mem64_or_less ? w72 : 1'bz; // AG
    wire w112 = ros_escape ? w62 : 1'bz;    // DA
    assign w119 = flow16 ? w52 : 1'bz;       // BE
    assign w127 = mem64_or_less ? w52 : 1'bz; // BC
    assign w134 = type2_ca ? w32 : 1'bz;     // BH
    assign w141 = alt_ipl ? w22 : 1'bz;      // FD
    assign w149 = hz50 ? w12 : 1'bz;         // FC
    assign w156 = flow16 ? w2 : 1'bz;        // FM
    assign w163 = flow16 ? w2 : 1'bz;        // FK
    assign w205 = mem64_or_less ? w105 : 1'bz; // BG
    // EC, note 1. D07 is wired to ground through the jumper.
    assign w213 = ros_escape ? w112 : w42;
    assign {w467, w474, w481} = 3'b000; // SC, FN, DC service grounds
endmodule
