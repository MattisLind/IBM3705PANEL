// 3705-II Volume II, PDF page 70. Local store R2 preselection and RR write conditions.
module cl003 (
    input wire w2, w9, w16, w23, w30, w37, w44, w51,
    input wire w58, w65, w72, w79, w86,
    output wire w117, w125, w132, w152, w172, w202
);
    wire w102, w109;
    assign w102 = ~w2; // AA
    assign w109 = ~w79 & ~w86; // AE
    assign w117 = ~w86; // AD
    assign w125 = ~w37; // AC

    // The three selectors share four product terms.
    wire r2 = (~w9 & ~w51) | (~w16 & ~w58) | (~w9 & ~w37) | (~w23 & ~w44);
    assign w132 = r2 & ~w65; // AG
    assign w152 = r2 & ~w79; // AF
    assign w172 = r2 & ~w72; // AB
    assign w202 = (~w51 & ~w102) | (~w30 & ~w109); // GC
endmodule
