// 3705-II Volume II, PDF page 72. Branch conditions and conditional local store write.
module cl005 (
    input wire w2, w4, w6, w8, w10, w12, w14, w16,
    input wire w18, w20, w22, w24, w26, w28, w30, w32,
    input wire w34, w36, w38, w40, w42, w44, w46, w48,
    input wire w50, w52, w54, w56, w58, w60, w62,
    output wire w117, w131, w138, w145, w303, w503
);
    wire w102, w123, w203, w316, w402;
    assign w117 = 1'b1; // AA tie up
    assign w102 = ~w20; // AB
    assign w123 = ~w48 & ~w50; // AG
    assign w131 = ~w54 & ~w60; // BA
    assign w138 = ~w54 & ~w62; // AH
    assign w145 = ~w36; // BC

    // Note 1, AC is a 3AO wired as a polarity hold. The w117 leg
    // is disabled. The w20/w316 leg retains the value outside T1.
    ald_polarity_hold AC (~w102, ~w58, w203);
    assign w316 = ~w203; // AE
    assign w303 = w24 | (~w26 & ~w62) | (~w28 & ~w60) | (~w32 & ~w203); // AD
    assign w402 = ~(~w38 | w44 | w46 | w303); // AF
    assign w503 = ~(~w18 | (~w8 & ~w402) | (~w10 & ~w22) | (~w6 & ~w30) |
                    (~w40 & ~w52) | (~w4 & ~w123) | (w2 & w56) |
                    (~w16 & ~w34) | (~w12 & ~w42) | (~w14 & w36)); // BB
endmodule
