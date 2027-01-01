// 3705-II Volume II, page 106. Hard stop and machine check.
module cu006 (
    input wire w2, w5, w8, w11, w14, w17, w20, w23,
    input wire w26, w29, w32, w35, w38, w41, w44, w47,
    input wire w50, w53, w56, w59, w62, w65, w68, w71,
    input wire w74, w77, w80, w83, w86,
    output wire w159, w171, w180, w189, w203, w239, w246, w304,
    output wire w325, w331, w480
);
    wire w102 = ~(w50 | w77);
    wire w109 = w53 | w65 | (~w2 & ~w38) | (~w5 & ~w38);
    wire w120 = (w56 & ~w62) | (~w17 & ~w47);
    wire w145, w149;
    assign w145 = (~w149 & ~w80) | (~w80 & ~w35 & ~w86);
    assign w149 = ~w145;
    assign w159 = ~w74 | (w11 & ~w38) | (~w32 & ~w83);
    assign w171 = ~w17 & ~w20 & ~w44 & ~w47;
    assign w180 = ~(w59 | (w8 & ~w38));
    assign w189 = ~(w8 & ~w38);
    ald_set_reset AH (w71 | (~w14 & ~w29) | (~w23 & ~w68) |
                      (~w5 & ~w23 & ~w38) | (~w26 & ~w59 & ~w102 & ~w109),
                      w80 | w120, w331);
    assign w203 = ~w331;
    assign w239 = ~w23 & ~w50 & ~w109;
    assign w246 = ~w145 & ~w41;
    assign w304 = ~(~w65 & w203);
    assign w325 = ~w41 & ~w203;
    assign w480 = 1'b1;
endmodule
