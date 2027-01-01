// 3705-II Volume IIa, page 118. Carry terms and condition write enable.
module cz002 (
    input wire w2, w5, w8, w11, w14, w17, w20, w23, w26, w29,
    input wire w32, w35, w38, w41, w44, w47, w50, w53, w56, w59,
    input wire w62, w65, w68, w71, w74, w77, w80, w83, w86, w89,
    output wire w123, w139, w160, w253, w304, w332
);
    wire w102 = ~(w47 ^ w62);
    wire w109 = ~w56 | (~w71 & ~w74 & ~w86);
    wire w113 = ~w109;
    wire w124 = ~w44 & (w41 | w47);
    assign w123 = ~w124;
    wire w130 = ~(w38 | (~w14 & ~w23));
    wire w140 = ~w50 & w77 & w80;
    assign w139 = ~w140;
    wire w145 = ~(w29 | w38);
    wire w151 = ~(w29 | ~w32);
    assign w160 = ~w26;
    wire w206 = ~((~w102 & ~w109) | (~w68 & ~w113));
    wire w230 = ~w139 & (w29 | ~w32);
    wire w237 = w17 & ~w139;
    assign w253 = (~w53 & ~w151) | (~w65 & ~w86 & ~w130) |
                  (~w11 & ~w23 & ~w50 & ~w83) | (~w11 & ~w23 & ~w86 & ~w89);
    assign w304 = (~w20 & ~w53 & ~w124) | (~w206 & ~w20 & ~w123) |
                  (~w50 & ~w59 & ~w130);
    assign w332 = ~((~w2 & ~w26) | (~w8 & ~w32 & ~w140) |
                    (~w5 & ~w145 & ~w230) | (~w2 & ~w35 & ~w237));
endmodule
