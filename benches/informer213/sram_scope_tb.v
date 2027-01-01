`timescale 1ns/1ps
module sram_scope_tb;
    reg clk = 0;
    always #10 clk = ~clk;
    wire [17:0] addr;
    wire [15:0] data;
    wire ce_n, oe_n, we_n, lb_n, ub_n, trig, good, bad;
    sram_scope dut(clk, addr, data, ce_n, oe_n, we_n, lb_n, ub_n, trig, good, bad);

    localparam HALF = 131072;
    reg [15:0] memory [0:2*HALF-1];
    integer last_write [0:2*HALF-1];
    integer cycle, tick;
    always @(posedge we_n) if (!ce_n) begin
        memory[addr] <= data;
        last_write[addr] <= cycle;
    end
    // Exercise both fault detection and recovery after the first valid read.
    wire inject = cycle == HALF + 1 || cycle == HALF + 2 || cycle == 2*HALF;
    reg [31:0] checks = 0, errors = 0;
    reg [79:0] snapshot;
    integer i;
    assign #(35,35,5) data = (!ce_n && !oe_n && we_n)
                             ? memory[addr] ^ {15'b0, inject} : 16'bz;

    reg [17:0] expected, read_addr;
    reg valid;
    reg writing, reading;
    initial begin
        // Model arbitrary power-up data guaranteed to disagree during warm-up.
        for (cycle = HALF; cycle < 2*HALF; cycle = cycle + 1)
            memory[cycle] = ~cycle[15:0];
        repeat (65536) begin
            @(posedge clk); #1;
            if ({ce_n, oe_n, we_n, lb_n, ub_n, trig, good, bad} !== 8'b11100000
                || addr !== 18'bz || data !== 16'bz) $fatal(1, "Startup");
        end
        // Warm up, verify both halves and cross the next half-sweep boundary.
        for (cycle = 0; cycle < 3*HALF + 2; cycle = cycle + 1) begin
            expected = cycle < HALF ? cycle :
                       cycle < 2*HALF ? 3*HALF-1-cycle :
                       cycle < 3*HALF ? cycle-2*HALF : 5*HALF-1-cycle;
            read_addr = ~expected;
            valid = cycle >= HALF;
            for (tick = 0; tick < 18; tick = tick + 1) begin
                @(posedge clk); #8;
                if (tick == 12) #9; // Check after 35 ns SRAM access, before 40 ns sample.
                if (tick == 12 && valid && last_write[addr] !== cycle - HALF)
                    $fatal(1, "Wrong read age at cycle %d", cycle);
                if (tick == 16 && valid) begin
                    checks = checks + 1;
                    if (inject) errors = errors + 1;
                end
                if (dut.checked_count !== checks || dut.mismatch_count !== errors)
                    $fatal(1, "Counter mismatch at cycle %d tick %d", cycle, tick);
                writing = tick >= 1 && tick < 7;
                reading = tick >= 9 && tick < 15;
                if ({lb_n,ub_n} !== 2'b00 ||
                    trig !== (tick == 0) ||
                    good !== (tick == 16 && valid && !inject) ||
                    bad !== (tick == 16 && valid && inject) ||
                    ce_n !== !((tick >= 2 && tick < 6) || (tick >= 10 && tick < 14)) ||
                    we_n !== !(tick >= 3 && tick < 5) ||
                    oe_n !== !(tick >= 11 && tick < 13) ||
                    addr !== (writing ? expected : reading ? read_addr : 18'bz) ||
                    data !== (writing ? expected[15:0] :
                             tick == 12 ? (valid ? read_addr[15:0] ^ {15'b0,inject} : expected[15:0]) : 16'bz))
                    $fatal(1, "Unexpected waveform at address %h tick %d", expected, tick);
            end
        end
        // Shift a frozen snapshot while the controller keeps running.
        repeat (4) @(negedge dut.tck);
        dut.user1.CAPTURE = 1;
        @(negedge dut.tck);
        dut.user1.CAPTURE = 0;
        dut.user1.SHIFT = 1;
        for (i = 0; i < 80; i = i + 1) begin
            snapshot[i] = dut.user1.TDO;
            @(negedge dut.tck);
        end
        if (snapshot !== {16'h3705, checks ^ (checks >> 1), 32'h00000002})
            $fatal(1, "Unexpected USER1 snapshot %h", snapshot);
        $display("PASS timing, warm-up, read age, full sweep, USER1 and %d mismatches in %d checks", errors, checks);
        $finish;
    end
endmodule

// Minimal simulation models for the Spartan-6 USER1 interface.
module BUFG(input I, output O);
    assign O = I;
endmodule

module BSCAN_SPARTAN6 #(parameter JTAG_CHAIN = 1) (
    output reg TCK = 0, CAPTURE = 0, SHIFT = 0,
    output SEL, TDI, DRCK, RESET, RUNTEST, TMS, UPDATE, input TDO
);
    always #13 TCK = ~TCK;
    assign SEL = 1;
    assign TDI = 0;
endmodule
