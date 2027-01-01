// 3705-II Volume III, page 79. Memory store selection and parity.
module dp993 (
    input wire w2, w6, w10, w14, w18, w22, w26, w30, w34, w38,
    input wire w42, w46, w50, w54, w58, w62, w66, w70, w74,
    output wire w131, w203, w216, w229, w242, w303, w332
);
    wire w102, w103, w116, w257;
    assign w102 = ~(w2 | ~w74);
    assign w103 = ~w102;
    assign w116 = ~w74;
    assign w131 = ~^{~w14, ~w18, ~w22, ~w26, ~w30, ~w46, ~w50, ~w58};
    assign w203 = (~w30 & ~w102) | (~w34 & ~w103);
    assign w216 = (~w46 & ~w102) | (~w38 & ~w103);
    assign w229 = (~w50 & ~w74) | (~w54 & ~w116);
    assign w242 = (~w74 & ~w58) | (~w116 & ~w66);
    assign w257 = ~((w62 ^ w131) | (~^{w34, w38, w42, ~w54, ~w66, w70}));
    assign w303 = ^{w203, w216, w229, w242, w6, ~w14, ~w18, ~w22, ~w26};
    assign w332 = ~(~w10 & ~w257);
endmodule
