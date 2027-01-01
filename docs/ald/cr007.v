// 3705-II Volume II, page 93. CRC to input data byte 1.
module cr007 (
    input wire w2, w6, w10, w14, w18, w22, w26, w30,
    input wire w34, w38, w42, w46, w50, w54, w58, w62,
    input wire w66, w70, w74, w78, w82, w86, w90,
    output wire w104, w119, w132, w145, w160, w173, w204, w217
);
    assign w104 = w50 | (~w2 & ~w38) | (~w6 & ~w90) | (~w42 & ~w54);
    assign w119 = (~w2 & ~w22) | (~w6 & ~w82) | (~w42 & ~w86);
    assign w132 = (~w2 & ~w10) | (~w6 & ~w70) | (~w42 & ~w74);
    assign w145 = w46 | (~w2 & ~w26) | (~w6 & ~w86) | (~w42 & ~w90);
    assign w160 = (~w2 & ~w14) | (~w6 & ~w74) | (~w42 & ~w62);
    assign w173 = (~w2 & ~w30) | (~w6 & ~w66) | (~w42 & ~w70);
    assign w204 = (~w2 & ~w18) | (~w6 & ~w78) | (~w42 & ~w82);
    assign w217 = (~w2 & ~w34) | (~w6 & ~w58) | (~w42 & ~w66);
endmodule
