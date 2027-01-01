// 3705-II Volume II, page 98. Data path selection.
module cs004 (
    input wire w2, w4, w6, w8, w10, w12, w14, w16,
    input wire w18, w20, w22, w24, w26, w28, w30, w32,
    input wire w34, w36, w38, w40, w42, w44, w46, w48,
    input wire w50, w52, w54, w56, w58, w60, w62, w64,
    input wire w66,
    output wire w132, w152, w174, w264, w304, w367, w369, w381,
    output wire w404, w420, w432, w439, w516
);
    wire w102 = ~(w54 | w58 | w60);
    wire w109 = ~w50;
    wire w116 = ~(w40 | w62);
    wire w123 = ~w24;
    wire w133 = ~w14 & ~w18;
    assign w132 = ~w133;
    wire w137 = ~w34;
    wire w144 = ~w22;
    assign w152 = ~(~w24 | w38);
    wire w158 = ~w8;
    assign w174 = ~(~w2 & ~w44);
    wire w202 = (~w52 & ~w14) | (~w102 & ~w10);
    wire w214 = (~w14 & ~w109) | (~w10 & ~w109);
    wire w227 = (~w2 & ~w44) | (~w12 & ~w116) | (~w36 & ~w64);
    wire w242 = ~((~w24 & ~w48) | (~w123 & ~w46));
    wire w250 = (~w10 & ~w137) | (~w42 & ~w32 & ~w144);
    assign w264 = ~w16 & ~w24;
    wire w306 = w202 | w214 | ~w28 | w227 | (~w4 & w64) |
                (~w10 & w66) | (~w22 & ~w32) | (~w242 & ~w30 & ~w56);
    assign w304 = ~w306;
    assign w367 = ~w242 & ~w30 & ~w56;
    assign w369 = w367;
    assign w381 = ~w250;
    assign w404 = ~((~w6 & ~w26) | (~w46 & ~w152) |
                    (~w250 & ~w4 & ~w64 & ~w133 & ~w306));
    assign w420 = ~(w250 | w202 | w214 | w227 | w133);
    assign w432 = ~(w202 | w227);
    assign w439 = ~(w202 | w214 | w227);
    wire w502 = (~w158 & ~w404) | (~w404 & ~w20);
    assign w516 = ~(w250 | w502 | w306 | w133);
endmodule
