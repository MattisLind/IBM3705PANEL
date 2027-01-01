// 3705-II ALD AA005, Volume II, PDF page 8.
// Adapter test leads
module aa005 (
    input wire w2, w12, w22,
    output wire sync1, sync2, address_compare
);
    // DB EXIT, top to bottom
    assign {sync1, sync2, address_compare} = {w12, w22, w2};
endmodule
