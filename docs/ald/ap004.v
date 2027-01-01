// 3705-II ALD AP004, Volume II, PDF page 27.
// Mode select rotor, active-high positions
module ap004 (
    input wire [7:1] contact,
    output wire w402, w411, w418, w425, w432, w437
);
    assign w402 = contact[7]; // spare
    assign w411 = contact[6]; // instruction step
    assign w418 = contact[5]; // address compare program stop
    assign w425 = contact[4]; // process
    assign w432 = contact[2]; // address compare interrupt
    assign w437 = contact[1]; // spare
endmodule
