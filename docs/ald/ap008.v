// 3705-II ALD AP008, Volume II, PDF page 31.
// Power system interface, compare and lamp test
module ap008 (
    input wire w2, w12, w22, w32, w42, w52, w62,
    input wire w72, compare_store, ce, lamp_test,
    output wire w239, w246, w304, w311, w317, w325, w332,
    output wire w451, w460, w465, w474, w481, meter_exit
);
    assign meter_exit = w2; // CV, EC8-4, exit to power system
    assign w304 = w12; // panel disable
    assign w311 = w32; // power off reset
    assign w317 = w22; // power on reset
    assign {w246, w239} = {w42, w52}; // phase A, B
    assign {w332, w325} = {w72, w62}; // sample A, B
    assign {w451, w460} = {~compare_store, compare_store};
    assign w465 = ce;
    assign w474 = lamp_test;
    assign w481 = w474; // AR
endmodule
