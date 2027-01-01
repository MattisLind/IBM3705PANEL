// 3705-II Volume II, PDF page 58. SDR to A-bus gates and parity.
module cf003 (
    input wire w2, w5, w8, w11, w14, w17, w20, w23,
    input wire w26, w29, w32, w35, w38, w41, w44, w47,
    input wire w50, w53, w56, w59, w62, w65, w68, w71,
    input wire w74, w77,
    output wire w103, w111, w304, w332, w381, w460, w479, w504,
    output wire w532, w539, w549
);
    wire w123, w144, w151, w202, w220, w230, w337, w365;
    wire w402, w430;
    assign w103 = w2; // AD
    assign w111 = w35 | w38 | w50 | ~w62; // AA
    assign w123 = ~w11; // CC
    assign w144 = ~^{~w56, ~w71, ~w74}; // BC
    assign w151 = ~(~w56 ^ ~w71); // AE
    assign w202 = ~w103 & (~w26 | w29 | w41); // AC
    assign w220 = ~((~w103 & ~w123) | (~w14 & ~w103)); // CM
    assign w230 = ~w20 & ~w44 & ~w103; // AB

    assign w304 = ~(~w111 & ~w202 & (w23 | w103) & (w47 | w103) & (w20 | w65 | w103)); // AG
    assign w332 = ~(~w111 & ~w230); // BE
    // BG
    assign w337 = ~((w202 & ~w144) | (~w17 & ~w74 & ~w103) |
                     (~w23 & ~w53 & ~w103) | (~w47 & ~w103 & ~w151));
    // Treat the -0.75 V feed as high on this model. A low here
    // unconditionally discards LA/BAL extension bits during I2.CD.
    assign w365 = 1'b1;
    assign w381 = ~(~w111 & ~w230 & ~w202 & (w23 | w103) & (w17 | w103)); // BB
    assign w402 = ~(w304 | (~w220 ^ w68)); // CA
    assign w430 = ~(w332 | (w77 ^ ~w337)); // BH
    assign w460 = ~(~w230 & ~w304 & (w8 | w365) & (w32 | w103) &
                     (w5 | ~w29) & (w17 | w103)); // BD
    assign w479 = ~(~w304 & (w17 | w103)); // AF
    assign w504 = ~w59 & ~w111 & ~w402; // CD, SDR 0.P
    assign w532 = ~w111 & ~w430; // BF
    assign w539 = ~(~w111 & ~w230 & (w23 | w103)); // BA
    assign w549 = ~(~w111 & ~w230 & ~w202 & (w23 | w103) & (w47 | w103)); // AH
endmodule
