// 3705-II ALD AU001, Volume II, PDF page 39.
// Unused entries, scope exit and supply connections
module au001 (
    input wire w2, w12,
    output wire w402, w404, w411, w418, w425, w432, w439,
    output wire scope, unused_exit
);
    assign scope = w12;
    assign unused_exit = w2;
    assign {w402, w404} = 2'bzz; // GH
    assign w411 = 1'b0; // GF service ground
    assign w418 = 1'bz; // GD spare indicator
    assign {w425, w432} = 2'b11; // +6 V to B4U3 and B4U2
    assign w439 = 1'bz; // EN card test reset
endmodule
