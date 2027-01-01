// 3705-II ALD AP006, Volume II, PDF page 29.
// Push buttons
module ap006 (
    input wire check_reset, reset, store, display, stop, start,
    output wire w402, w411, w416, w425, w432, w439, w446,
    output wire w453, w458, w467, w474, w481
);
    // Each pair is OUT (normally closed), IN (pressed).
    assign {w402, w411} = {~check_reset, check_reset};
    assign {w416, w425} = {~reset, reset};
    assign {w432, w439} = {~store, store};
    assign {w446, w453} = {~display, display};
    assign {w458, w467} = {~stop, stop};
    assign {w474, w481} = {~start, start};
endmodule
