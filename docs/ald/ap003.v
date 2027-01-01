// 3705-II ALD AP003, Volume II, PDF page 26.
// Diagnostic control rotor, active-low positions
module ap003 (
    input wire [12:1] contact,
    output wire w402, w411, w416, w425, w432, w439, w446,
    output wire w453
);
    // Index is the SW terminal number. T01 and T07 have no CV exit.
    assign w402 = ~contact[10]; // single address test pattern
    assign w411 = ~contact[11]; // storage scan
    assign w416 = ~contact[12]; // single address scan
    assign w425 = ~contact[9];  // storage test pattern
    assign w432 = ~contact[6];  // clock step
    assign w439 = ~contact[5];  // diagnostic process
    assign w446 = ~contact[2];  // CC check hard stop
    assign w453 = ~contact[4];  // bypass check stop
endmodule
