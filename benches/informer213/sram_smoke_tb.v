`timescale 1ns/1ps
module sram_smoke_tb;
    reg clk = 0;
    always #10 clk = !clk;
    reg reset_n = 0, corrupt = 0;
    wire ce_n, oe_n, we_n, lb_n, ub_n, passed, failed;
    wire [3:0] addr;
    wire [15:0] data;
    reg [15:0] ram [0:15];

    sram_smoke #(.ADDRESS_BITS(4)) dut (
        .clk(clk), .reset_n(reset_n), .sram_addr(addr), .sram_data(data),
        .sram_ce_n(ce_n), .sram_oe_n(oe_n), .sram_we_n(we_n),
        .sram_lb_n(lb_n), .sram_ub_n(ub_n), .passed(passed), .failed(failed)
    );
    assign data = !ce_n && !oe_n ? ram[addr] ^ {15'b0, corrupt} : 16'bz;
    always @(negedge clk) begin
        if (!oe_n && !we_n) $fatal(1, "concurrent read and write");
        if (!ce_n && !we_n && !lb_n && !ub_n) ram[addr] = data;
    end

    initial begin
        repeat (2) @(negedge clk);
        #1 reset_n = 1;
        wait (passed || failed);
        if (!passed) $fatal(1, "good SRAM sweep failed");
        @(negedge clk);
        #1 reset_n = 0;
        corrupt = 1;
        repeat (2) @(negedge clk);
        #1 reset_n = 1;
        wait (passed || failed);
        if (!failed) $fatal(1, "corrupt SRAM read passed");
        $display("SRAM smoke: good sweep and corrupt read passed");
        $finish;
    end

    initial begin
        repeat (2000) @(posedge clk);
        $fatal(1, "SRAM sweep timed out");
    end
endmodule
