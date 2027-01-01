// 3705-II Volume III, page 33. Local store, B and LAR.
module dj002 (
    input wire w2, w5, w8, w11, w14, w17, w20, w23, w26, w29,
    input wire w32, w35, w38, w41, w44, w47, w50, w53, w56, w59,
    input wire w62, w65, w68, w71,
    output wire w253, w260, w267, w311, w314, w317, w404, w418, w425, w432,
    output wire w439, w446, w473
);
    wire w111, w153, w160, w167;
    // Active-low address and data. Model a write at the falling edge of the write line.
    wire [4:0] address = ~{w2, w5, w8, w14, w17};
    reg [2:0] store [0:31];
    always @(negedge w11)
        if (~w38) store[address] <= {w62, w65, w68};
    wire [2:0] selected = w111 ? {w44, w47, w50} : store[address];
    ald_polarity_hold b0 (w71 | w41, w41 | selected[2], w311);
    ald_polarity_hold b1 (w71 | w41, w41 | selected[1], w314);
    ald_polarity_hold b2 (w71 | w41, w41 | selected[0], w317);
    assign w111 = ~w35;
    ald_polarity_hold hold_153 (w32, w59, w153);
    ald_polarity_hold hold_160 (w32, w56, w160);
    ald_polarity_hold hold_167 (w32, w53, w167);
    assign w253 = ~w29 & ~w153;
    assign w260 = ~w29 & ~w160;
    assign w267 = ~w29 & ~w167;
    assign w425 = ~w311;
    assign w432 = ~w317 ^ w20;
    assign w439 = ~w314 ^ w23;
    assign w446 = ~w311 ^ w26;
    assign w473 = 1'b1;
    assign w404 = ~w317;
    assign w418 = ~w314;
endmodule
