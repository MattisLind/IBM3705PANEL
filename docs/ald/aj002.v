// 3705-II ALD AJ002, Volume II, PDF page 21.
// Memory size installed jumpers, B4E2
module aj002 (
    input wire [3:0] installed,
    output wire w404, w411, w418, w426, w432
);
    // Installed bits 3..0 select 256, 128, 64, 32 K respectively.
    assign w432 = 1'b1; // tie up
    assign w404 = installed[0] ? w432 : 1'bz; // CF / DF
    assign w411 = installed[1] ? w432 : 1'bz; // CE / DE
    assign w418 = installed[2] ? w432 : 1'bz; // CB / DB
    assign w426 = installed[3] ? w432 : 1'bz; // CC / DC
endmodule
