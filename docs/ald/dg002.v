// 3705-II Volume III, page 14. Local store, B and LAR.
module dg002 (
    input wire w2, w6, w10, w14, w18, w22, w26, w30, w34, w38,
    input wire w42, w46, w50, w54, w58, w62, w66, w70, w74, w78,
    input wire w82, w86,
    output wire w239, w246, w311, w314, w317, w404, w418, w425, w432, w452
);
    wire w111, w139, w146;
    // Active-low address and data. Model a write at the falling edge of the write line.
    wire [4:0] address = ~{w6, w10, w14, w22, w26};
    reg [2:0] store [0:31];
    always @(negedge w18)
        if (~w2) store[address] <= {w86, w74, w78};
    wire [2:0] selected = w111 ? {w54, w58, w62} : store[address];
    ald_polarity_hold b0 (w82 | w50, w50 | selected[2], w311);
    ald_polarity_hold b1 (w82 | w50, w50 | selected[1], w314);
    ald_polarity_hold b2 (w82 | w50, w50 | selected[0], w317);
    assign w111 = ~w46;
    ald_polarity_hold hold_139 (w42, w70, w139);
    ald_polarity_hold hold_146 (w42, w66, w146);
    assign w239 = ~w38 & ~w139;
    assign w246 = ~w38 & ~w146;
    assign w425 = ~w317 ^ w30;
    assign w432 = ~w314 ^ w34;
    assign w452 = 1'b1;
    assign w404 = ~w317;
    assign w418 = ~w314;
endmodule
