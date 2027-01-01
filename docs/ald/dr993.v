// 3705-II Volume III, page 87. Memory store selection and parity.
module dr993 (
    input wire w2, w6, w10, w14, w18, w22, w26, w30, w34, w38,
    input wire w42, w46, w50, w54, w58, w62, w66, w70, w74,
    output wire w103, w218, w231, w244, w257, w304, w311
);
    wire w113, w114, w123, w205;
    assign w103 = ~^{~w18, ~w22, ~w26, ~w30, ~w34, ~w50, ~w54, ~w62};
    assign w113 = ~(w2 | ~w10);
    assign w114 = ~w113;
    assign w123 = ~w10;
    assign w205 = ~((w66 ^ w103) | (^{w38, w42, w46, ~w58, ~w70, ~w74}));
    assign w218 = (~w34 & ~w113) | (~w38 & ~w114);
    assign w231 = (~w50 & ~w113) | (~w42 & ~w114);
    assign w244 = (~w54 & ~w10) | (~w58 & ~w123);
    assign w257 = (~w10 & ~w62) | (~w123 & ~w70);
    assign w304 = ~(~w14 & ~w205);
    assign w311 = ^{w218, w231, w244, w257, w6, ~w18, ~w22, ~w26, ~w30};
endmodule
