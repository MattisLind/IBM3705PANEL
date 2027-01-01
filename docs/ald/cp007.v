// 3705-II Volume II, page 82. Interval timer and IPL countdown.
module cp007 (
    input wire w2, w11, w20, w29, w38, w47, w56, w65, w74, w83,
    output wire w305, w438, w515, w546
);
    wire w105, w202;
    ald_set_reset AA (~w11 & ~w65, ~w11 & ~w74, w105);
    wire w103 = ~w105;
    ald_set_reset BD (~w20 & w103, w56 | (~w20 & w105), w202);
    wire w204 = ~w202;
    // AC, AD, CF, BA and BC form a circulating pulse. Snapshot
    // the previous stages together to avoid zero-delay ripple.
    reg w307, w402, w502, w413, complete;
    assign w515 = ~complete;
    wire w526 = ~w307 & ~w402 & ~w502 & ~w413 & (w2 | w515);
    always @(posedge w204 or posedge w56)
        if (w56)
            {complete, w413, w502, w402, w307} <= 5'b0;
        else
            {complete, w413, w502, w402, w307} <= {w413, w502, w402, w307, w526};
    assign w305 = ~w307;
    wire w424, started, qualified;
    ald_set_reset AE (w307 & w202, w56 | (w305 & w202), w424);
    ald_set_reset AG (w307, w83, started);
    assign w438 = ~started;
    ald_set_reset AH (w47 | w424, w38, qualified);
    wire w536 = ~qualified;
    assign w546 = ~w29 & ~w536;
endmodule
