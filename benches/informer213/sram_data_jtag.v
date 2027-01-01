// USER1 shifts a completed, frozen result least-significant bit first.
module sram_data_jtag (
    input clk, reset_n,
    output [17:0] sram_addr,
    inout [15:0] sram_data,
    output sram_ce_n, sram_oe_n, sram_we_n, sram_lb_n, sram_ub_n,
    output led, failed
);
    wire done;
    wire [16:0] tested, errors;
    wire [15:0] first_expected, first_actual, error_bits;
    sram_data_test test (
        .clk(clk), .reset_n(reset_n), .sram_addr(sram_addr), .sram_data(sram_data),
        .sram_ce_n(sram_ce_n), .sram_oe_n(sram_oe_n), .sram_we_n(sram_we_n),
        .sram_lb_n(sram_lb_n), .sram_ub_n(sram_ub_n), .led(led), .failed(failed),
        .done(done), .tested(tested), .errors(errors), .first_expected(first_expected),
        .first_actual(first_actual), .error_bits(error_bits)
    );

    wire tck_raw, tck, capture, shift, selected, tdi;
    (* ASYNC_REG = "TRUE" *) reg done_meta = 0, done_jtag = 0;
    reg [95:0] scan = 0;
    BSCAN_SPARTAN6 #(.JTAG_CHAIN(1)) user1 (
        .TCK(tck_raw), .CAPTURE(capture), .SHIFT(shift), .SEL(selected),
        .TDI(tdi), .TDO(scan[0]), .DRCK(), .RESET(), .RUNTEST(), .TMS(), .UPDATE()
    );

    // Keep clock skew between adjacent scan bits within the hold budget.
    BUFG jtag_clock (.I(tck_raw), .O(tck));

    // Once done crosses into TCK, the payload has already stopped changing.
    // Asserting board reset invalidates the snapshot and starts a fresh test.
    always @(posedge tck or negedge reset_n) begin
        if (!reset_n) begin
            done_meta <= 0;
            done_jtag <= 0;
        end else begin
            done_meta <= done;
            done_jtag <= done_meta;
        end
    end

    always @(posedge tck) begin
        if (selected && capture)
            scan <= done_jtag ? {12'h370, error_bits, first_actual, first_expected,
                                 errors, tested, failed, 1'b1} : {12'h370, 84'b0};
        else if (selected && shift)
            scan <= {tdi, scan[95:1]};
    end
endmodule
