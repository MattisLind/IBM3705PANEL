// 3705-II Volume II, page 75. Frame select and memory diagnostic register.
module cm003 (
    input wire w2, w11, w20, w29, w38, w47, w56, w65, w74, w83,
    output wire w104, w118, w125, w128, w131, w136, w203
);
    wire w103 = w56 | w65; // AD
    assign w104 = w103;
    wire w110 = ~w47 & ~w83; // AA
    // AE stores the negative allow signal. Store overrides the
    // output-79 path while memory reset is being sampled.
    ald_set_reset AE (w103 | (w2 & w11), ~w11 & w110, w203);
    assign w118 = ^{~w29, ~w38, w74}; // AC
    wire [2:0] frame = {~w38, ~w29, ~w20}; // AB
    assign w125 = frame == 3'd1;
    assign w128 = frame == 3'd3;
    assign w131 = frame == 3'd5;
    assign w136 = frame == 3'd7;
endmodule
