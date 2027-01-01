// 3705-II Volume II, page 99. M bus byte selection.
module cs005 (
    input wire w2, w10, w18, w26, w34, w42, w50, w58,
    input wire w66, w74, w82,
    output wire w401, w404, w405, w507, w525, w536, w546
);
    wire w103 = ~w26;
    wire w117 = ~(w2 | w66 | (~w42 & ~w58) | (~w18 & w74 & w82));
    wire w138 = ~(w2 | w66 | (~w34 & ~w58) | (~w18 & w74 & ~w82));
    // AH/BB phase-level model. Sample I1.XA in A and transfer
    // the previous sample into BB at the following T0. BA buffers
    // the common active-low clock. No artificial propagation delays.
    wire w212 = w103;
    reg w202, phase;
    always @(negedge w103) w202 <= ~w10;
    always @(negedge w212) phase <= w202;
    wire w303 = ~phase;
    wire w218 = ~(w117 & ~w50);
    wire w220 = ~(~w117 & ~w50);
    wire w238 = ~(w138 & ~w50);
    wire w240 = ~(~w138 & ~w50);
    // SJ (XTCAD) has five positive consumers and a wedged
    // output at the bottom of the block to SD and SB.
    assign w401 = ~w303 & ~w50;
    wire w402 = w401;
    wire w403 = w401;
    assign w404 = w401;
    assign w405 = w401;
    wire w406 = ~w401;
    assign w507 = ~(~w406 | ~w218);
    assign w525 = ~(~w403 & ~w220);
    assign w536 = ~(~w238 | ~w406);
    assign w546 = ~(~w402 & ~w240);
endmodule
