`timescale 1ns/1ps

module sram_data_test_tb;
    reg clk = 0, reset_n = 0;
    always #10 clk = ~clk;

    wire [17:0] addr;
    wire [15:0] data;
    wire ce_n, oe_n, we_n, lb_n, ub_n, led, failed, done;
    wire [16:0] tested, errors;
    wire [15:0] first_expected, first_actual, error_bits;
    reg [15:0] memory;
    reg inject = 0;
    integer writes = 0, reads = 0;
    time write_start, write_end, write_data_valid;

    assign #(12, 12, 3) data = !ce_n && !oe_n ?
        (memory ^ (inject ? 16'h0100 : 16'h0000)) : 16'bz;

    sram_data_test dut (
        .clk(clk), .reset_n(reset_n), .sram_addr(addr), .sram_data(data),
        .sram_ce_n(ce_n), .sram_oe_n(oe_n), .sram_we_n(we_n),
        .sram_lb_n(lb_n), .sram_ub_n(ub_n), .led(led), .failed(failed),
        .done(done), .tested(tested), .errors(errors), .first_expected(first_expected),
        .first_actual(first_actual), .error_bits(error_bits)
    );

    always @(data)
        if (oe_n && data === 16'haaaa)
            write_data_valid = $time;

    always @(negedge we_n) begin
        write_start = $time;
        if (write_start - write_data_valid != 20 || addr !== 0 ||
            data !== 16'haaaa || ce_n || lb_n || ub_n || !oe_n)
            $fatal(1, "Write asserted before address and data setup");
    end

    always @(posedge we_n)
        if (reset_n) begin
            write_end = $time;
            if (write_end - write_start != 20 || data !== 16'haaaa || addr !== 0 ||
                ce_n || lb_n || ub_n || !oe_n)
                $fatal(1, "Invalid write pulse");
            memory = data;
            writes = writes + 1;
            #19;
            if (data !== 16'haaaa || addr !== 0 || !oe_n)
                $fatal(1, "Write data and address did not hold after WE rose");
        end

    always @(negedge oe_n) begin
        reads = reads + 1;
        if ($time - write_end != 40 || addr !== 0 || !we_n ||
            ce_n || lb_n || ub_n || data !== 16'bz)
            $fatal(1, "Read asserted before turnaround completed");
    end

    task run_test(input reg corrupt);
        begin
            @(negedge clk);
            reset_n = 0;
            inject = corrupt;
            writes = 0;
            reads = 0;
            repeat (3) @(negedge clk);
            reset_n = 1;
            wait(done);
            repeat (3) @(negedge clk);
            if (tested !== 17'd1 || writes != 1 || reads != 1 ||
                errors !== {16'b0, corrupt} || failed !== corrupt || led !== !corrupt ||
                first_expected !== 16'haaaa ||
                first_actual !== (corrupt ? 16'habaa : 16'haaaa) ||
                error_bits !== (corrupt ? 16'h0100 : 16'h0000))
                $fatal(1, "Wrong result for injected fault=%b", corrupt);
        end
    endtask

    initial begin
        run_test(0);
        run_test(1);
        $display("PASS: one 0xAAAA write/read, setup and hold, bus turnaround, and fault capture");
        $finish;
    end

    initial begin
        #3000000;
        $fatal(1, "Test timeout");
    end
endmodule
