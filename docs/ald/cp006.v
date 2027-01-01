// 3705-II Volume II, page 81. Usage meter.
// AJ is the external test pin. Treat the pulse-driven FL chain as
// simultaneous transfers at the start of the active-low timer bid.
module cp006 (
    input wire w2, w12, w22, w32, w42, w52, test_pin,
    output wire w218, w303
);
    assign w218 = test_pin;
    wire w102 = ~w22 & ~w42;
    wire w204;
    reg w309, w409, w509, w420, w520;
    ald_set_reset AB (~w12 | (~w2 & ~w102), w520, w204);
    wire w202 = ~w204;
    assign w303 = ~w52 & ~w202;
    always @(negedge w32 or posedge w218)
        if (w218)
            {w420, w509, w409, w309} <= 4'b0;
        else
            {w420, w509, w409, w309} <= {w509, w409, w309,
                w204 & ~w309 & ~w409 & ~w509 & ~w420};
    always @(negedge w32 or posedge w202)
        if (w202) w520 <= 1'b0;
        else w520 <= w420;
endmodule
