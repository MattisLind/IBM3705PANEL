// 3705-II Volume II, PDF page 61. Output 78 error injection and firing sequence.
module ck001 (
    input wire w2, w8, w14, w20, w26, w32, w38, w44,
    input wire w50, w56, w62, w68, w74, w80,
    output wire w180, w207, w216, w317, w339, w348, w360, w374,
    output wire w504
);
    wire w103, w104, aa_set, w110, w131, w152, w167, ready;
    wire w302, w303, remember, w326, w406;
    // PH data and control are both low-true. AH, AG, AF expose Q-bar.
    assign w104 = ~w103; // BA
    ald_polarity_hold BA (~w50, ~w62, w103);
    ald_polarity_hold AH (~w50, w68, w131);
    ald_polarity_hold AG (~w50, w74, w152);
    ald_polarity_hold AF (~w50, w80, w167);
    assign w180 = ~w50; // AC

    ald_set_reset AA (~w50, ~w8, aa_set);
    assign w110 = ~aa_set; // AA
    assign w207 = ~((~w32 & ~w104) | (~w38 & ~w103)); // CE
    ald_set_reset AD (~w2 & ~w110, ~w2 & ~w317, ready);
    assign w216 = ~ready; // AD
    ald_set_reset BG (~w207 & ~w14 & ~w216, ~w50, remember);
    assign w317 = ~remember; // BG

    assign w302 = ~w207 & ~w44 & ~w56 & ~w216; // AB
    assign w303 = ~w302; // AB
    assign w326 = ~(~w207 & ~w56 & ~w216); // BB
    assign w339 = ~w207 & ~w56 & ~w216 & w103; // BE
    assign w348 = ~w207 & ~w20 & ~w56 & ~w216 & ~w152; // BD
    assign w360 = ~(~w207 & ~w20 & ~w56 & ~w216 & ~w167); // BC
    assign w374 = ~(~w207 & ~w20 & ~w56 & ~w216); // AE
    assign w406 = ~((~w14 & ~w303) | (~w302 & ~w26 & ~w326)); // CF
    assign w504 = ~w406 & ~w131; // BF
endmodule
