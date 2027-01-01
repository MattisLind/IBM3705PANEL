// 3705-II Volume II, page 92. CRC to input data byte 0.
module cr006 (
    input wire w2, w5, w8, w11, w14, w17, w20, w23,
    input wire w26, w29, w32, w35, w38, w41, w44, w47,
    input wire w50, w53, w56, w59, w62, w65, w68, w71,
    output wire w104, w114, w127, w140, w153, w166, w179, w204,
    output wire w217
);
    ald_set_reset AC (~w5 & ~w71, w2, w104);
    assign w114 = (~w8 & ~w23) | (~w11 & ~w56) | (~w44 & w14);
    assign w127 = (~w8 & ~w29) | (~w11 & ~w59) | (~w44 & ~w62);
    assign w140 = (~w8 & ~w35) | (~w11 & ~w65) | (~w44 & ~w68);
    assign w153 = (~w8 & ~w20) | (~w11 & ~w53) | (~w44 & ~w56);
    assign w166 = (~w8 & ~w32) | (~w11 & ~w62) | (~w44 & ~w65);
    assign w179 = (~w8 & ~w26) | (~w11 & w14) | (~w44 & w17);
    assign w204 = (~w8 & ~w41) | (~w11 & ~w50) | (~w44 & ~w53);
    assign w217 = (~w8 & ~w38) | (~w11 & ~w47) | (~w44 & ~w50);
endmodule
