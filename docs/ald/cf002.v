// 3705-II Volume II, PDF page 57. Force constants and A-bus bits.
module cf002 (
    input wire w2, w6, w10, w14, w18, w22, w26, w30,
    input wire w34, w38, w42, w46, w50, w54, w58, w62,
    input wire w66, w70, w74, w78, w82, w86,
    output wire w104, w105, w158, w171, w172, w179, w203, w205,
    output wire w207, w209, w211, w213, w215, w217, w260, w268,
    output wire w270, w276, w283, w304, w311, w318, w325, w332,
    output wire w339, w346, w353, w360, w381, w403
);
    assign w105 = ~w2 & ~w30; // AA
    assign w104 = ~w105; // AA
    assign w158 = (~w22 & w70) | (~w14 & ~w26) | (~w10 & ~w38); // AB
    assign w171 = ~w14 & ~w42 & (w66 | w74); // AD
    assign w172 = ~w171; // AD
    assign w179 = (~w34 & ~w46) | (~w70 & ~w22); // AF
    assign w260 = ~w6 | ~w18 | w158; // AC
    assign w268 = w62; // CA
    assign w270 = w62; // CA
    assign w276 = ~w30; // CD
    assign w283 = w54; // BH

    // BC, low-true DCD outputs 8 through 15 in ascending order.
    wire [3:0] code = {~w104, ~w78, ~w82, ~w86};
    assign {w217, w215, w213, w211, w209, w207, w205, w203} =
        ~(code[3] ? (8'b1 << code[2:0]) : 8'b0);

    assign w304 = ~w217 & ~w50; // BG
    assign w311 = ~w215 & ~w50; // BF
    assign w318 = ~w213 & ~w50; // BE
    assign w325 = ~w211 & ~w50; // BD
    assign w332 = ~w209 & ~w50; // BB
    assign w339 = ~w207 & ~w50; // BA
    assign w346 = ~w205 & ~w50; // AH
    assign w353 = ~w203 & ~w50; // AG
    assign w360 = w179 | w58 | w260 | w171; // CC
    assign w381 = w179 | w260 | w171 | (~w2 & ~w30); // CB
    assign w403 = w179 | w260 | w171; // AE
endmodule
