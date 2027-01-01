// 3705-II Volume II, page 88. BSC and R parity network.
module cr002 (
    input wire w2, w6, w10, w14, w18, w22, w26, w30,
    input wire w34, w38, w42, w46, w50, w54, w58, w62,
    input wire w66, w70, w74,
    output wire w103, w111, w119, w138, w152, w159, w167, w174,
    output wire w180, w188, w203, w245, w251, w257, w265, w271,
    output wire w278, w303, w331
);
    wire w126 = ~(w38 ^ w42 ^ w70 ^ w74);
    // BA uses margin wire 18 for the second input (the scan resembles 19).
    assign w103 = ~(w14 ^ w18 ^ w46 ^ w50);
    assign w111 = ~(w22 ^ w26 ^ w54 ^ w58);
    assign w119 = ~(w30 ^ w34 ^ w62 ^ w66);
    assign w138 = ~(w14 ^ w46);
    assign w152 = ~(w38 ^ w70);
    assign w159 = ~(w34 ^ w38 ^ w66 ^ w70);
    assign w167 = ~(w34 ^ w66);
    assign w174 = ~(w30 ^ w62);
    assign w180 = ~(w26 ^ w30 ^ w58 ^ w62);
    assign w188 = ~(w26 ^ w58);
    assign w203 = ~w103 ^ ~w111 ^ ~w119 ^ w126;
    assign w245 = ~w2 ^ w126;
    assign w251 = ~(w22 ^ w54);
    assign w257 = ~(w18 ^ w22 ^ w50 ^ w54);
    assign w265 = ~(w18 ^ w50);
    assign w271 = ~(~w6 ^ w42 ^ w74);
    assign w278 = ~(w42 ^ w74);
    assign w303 = ~(~w10 ^ ~w203);
    assign w331 = ~(w14 ^ w46 ^ ~w203);
endmodule
