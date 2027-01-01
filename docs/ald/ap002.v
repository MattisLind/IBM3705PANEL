// 3705-II ALD AP002, Volume II, PDF page 25.
// Panel data switches D and E
module ap002 (
    input wire w2, w12,
    input wire [0:3] d, e,
    output wire w104, w118, w132, w146, w160, w174, w188,
    output wire w274
);
    // D contacts T06,07,09,10 and E contacts T11,12,14,15.
    assign {w274, w188, w174, w160} = {4{~w2}} & d;
    assign {w146, w132, w118, w104} = {4{~w12}} & e;
endmodule
