// 3705-II ALD AP007, Volume II, PDF page 30.
// Channel toggles and push buttons
module ap007 (
    input wire ch2_b, ch2_a, ch1_b, ch1_a, load, interrupt,
    output wire w404, w411, w418, w425, w432, w439, w446,
    output wire w453, w460, w467, w474, w481
);
    // B toggles have reversed terminal order. High means enabled.
    assign {w404, w411} = {ch2_b, ~ch2_b};
    assign {w418, w425} = {~ch2_a, ch2_a};
    assign {w432, w439} = {ch1_b, ~ch1_b};
    assign {w446, w453} = {~ch1_a, ch1_a};
    assign {w460, w467} = {~load, load};
    assign {w474, w481} = {~interrupt, interrupt};
endmodule
