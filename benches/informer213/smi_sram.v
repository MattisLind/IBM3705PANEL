// Asynchronous 16-bit SMI window into 256K words. SA and SD must
// meet setup and hold at the rising (trailing) edge of SWE_N.
module smi_sram(
    input [5:0] sa,
    input soe_n, swe_n,
    inout [15:0] sd,
    output [17:0] sram_addr,
    inout [15:0] sram_data,
    output sram_ce_n, sram_oe_n, sram_we_n, sram_lb_n, sram_ub_n
);
    reg [15:0] low = 0;
    reg [1:0] high = 0;
    always @(posedge swe_n) begin
        if (soe_n && sa == 0) low <= sd;
        if (soe_n && sa == 1) high <= sd[1:0];
    end

    wire selected = sa == 2;
    assign sram_addr = {high, low};
    assign sram_ce_n = !selected;
    assign sram_lb_n = !selected;
    assign sram_ub_n = !selected;
    assign sram_oe_n = !selected || soe_n || !swe_n;
    assign sram_we_n = !selected || swe_n || !soe_n;

    // Keep write data independent of WE to preserve the Pi's hold time.
    assign sram_data = selected && soe_n ? sd : 16'bz;
    assign sd = !soe_n && swe_n && sa <= 2 ?
                (selected ? sram_data : sa[0] ? {14'b0, high} : low) : 16'bz;
endmodule
