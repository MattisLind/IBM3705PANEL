// 3705-II Volume II, PDF page 67. Program level 1 and machine check requests.
module ck007 (
    input wire w2, w5, w8, w11, w14, w17, w20, w23,
    input wire w26, w29, w32, w35, w38, w41, w44, w47,
    input wire w50, w53, w56, w59, w62, w65, w68, w71,
    output wire w137, w204, w304, w404
);
    wire w102, w110, w123;
    assign w102 = ~w8 | w50; // AA
    assign w110 = ~w23 | ~w32; // BH
    assign w123 = ~w20 | ~w29; // BK
    assign w137 = ~w71; // AD
    assign w204 = w11 | w102; // AC
    assign w304 = ~((~w44 & ~w65) | (~w44 & ~w68) |
                    (~w44 & ~w62 & ~w204) | (~w44 & ~w47 & ~w62)); // AB
    assign w404 = ~(w123 | w110 | ~w2 | ~w5 | ~w14 | ~w17 | ~w26 |
                    w35 | w38 | w41 | ~w53 | ~w56 | ~w59 | w71 | ~w304); // AE
endmodule
