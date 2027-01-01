`timescale 1ns/1ps
module ald_ipl_tb;
    integer copied=0, issued=0;
    reg clk=0, por=1, test_reset=0, load_button=0, sample_a=1;
    always #62.5 clk = ~clk;
    // Accelerated external power-system samples.
    always #500 sample_a = ~sample_a;
    wire [0:3] display_b;
    wire load_lamp, panel_lamp, hard_stop_lamp, test_lamp, wait_lamp;
    wire reset, ipl1, ipl2, bootstrap, loaded, countdown_n;
    wire req, retire, fault, error, hard_stop, ready;
    wire [17:0] addr, pc;
    wire [1:0] be;
    wire [15:0] wd, ir;
    reg [15:0] mem [0:65535], expected [0:255];
    wire [15:0] rd = mem[addr[16:1]];
    reg ack=0, cmd_valid=0, data_valid=0;
    wire data_ready, response_valid;
    wire [7:0] response;
    reg [7:0] data;
    // Same 14-byte IPL record and terminal branch as sim/replay.cpp.
    localparam [111:0] payload = 112'ha803_000e_11c8_800c_5144_5774_a803;
    task channel_load;
        integer n;
        begin
            @(negedge clk);
            cmd_valid=1;
            do @(posedge clk); while (ready !== 1);
            @(negedge clk);
            cmd_valid=0;
            data_valid=1;
            for (n=0; n<14; n=n+1) begin
                data=payload[111-n*8 -: 8];
                do @(posedge clk); while (data_ready !== 1);
                @(negedge clk);
            end
            data_valid=0;
            wait(response_valid);
            if (response !== 8'h0c) $fatal(1,"channel status %h",response);
            wait(retire && pc == 18'h40c);
            if (ir !== 16'ha803 || dut.backplane.branch !== 1'b1)
                $fatal(1,"terminal branch %h",ir);
            for (n=0; n<7; n=n+1)
                if (mem[16'h200+n] !== payload[111-n*16 -: 16])
                    $fatal(1,"channel storage word %0d",n);
            $display("Channel status 0C, payload executing at 0040C");
        end
    endtask
    ald_ipl dut (.clk(clk), .por(por), .test_reset(test_reset),
        .load_button(load_button), .reset_button(1'b0),
        .load_lamp(load_lamp), .panel_lamp(panel_lamp), .hard_stop_lamp(hard_stop_lamp),
        .test_lamp(test_lamp), .wait_lamp(wait_lamp), .display_b(display_b),
        .sample_a(sample_a), .sample_b(~sample_a), .reset(reset),
        .ipl1(ipl1), .ipl2(ipl2), .bootstrap(bootstrap), .loaded(loaded),
        .countdown_n(countdown_n), .req(req), .addr(addr), .be(be), .wd(wd),
        .ack(ack), .rd(rd), .retire(retire), .pc(pc), .ir(ir),
        .fault(fault), .error(error), .hard_stop(hard_stop), .cmd_ready(ready),
        .cmd_valid(cmd_valid), .cmd(8'h05), .count(16'd14), .data_valid(data_valid),
        .data_ready(data_ready), .response_valid(response_valid), .response(response),
        .data(data), .response_ready(1'b1));

    initial begin
        if ($test$plusargs("wave")) begin
            $dumpfile("build/ald/ipl.vcd");
            $dumpvars(1,ald_ipl_tb,dut,dut.backplane);
        end
        $readmemh("build/ros.hex",expected);
        #1 test_reset = 1;
        #25 test_reset = 0;
        #2000;
        if (reset !== 1) $fatal(1,"power-on reset missing");
        por=0;
        repeat (2) begin
            #500 load_button=1;
            #3000;
            @(negedge sample_a);
            #1;
            if (display_b !== 4'b0001) $fatal(1,"phase 1 lights %b",display_b);
            if ({ipl1,ipl2,bootstrap,req} !== 4'b1000)
                $fatal(1,"LOAD did not return to phase 1");
            load_button=0;
            wait(bootstrap);
            if (countdown_n !== 0)
                $fatal(1,"bootstrap before countdown");
            wait(reset === 0);
            @(negedge sample_a);
            #1;
            if (display_b !== 4'b0010) $fatal(1,"phase 2 lights %b",display_b);
            wait(loaded);
            if (copied !== 512) $fatal(1,"incomplete copy %d",copied);
            wait(!ipl1);
            for (integer j=0; j<256; j=j+1)
                if (^mem[j] === 1'bx || mem[j] !== expected[j])
                    $fatal(1,"bad ROS word %d",j);
            wait(retire);
            if (pc !== 18'h10 || ir !== expected[8]) $fatal(1,"bad entry %h %h",pc,ir);
            $display("512 bytes loaded, first retirement PC=%h IR=%h",pc,ir);
            wait(ready);
            $display("Channel ready after %0d instructions",issued);
            @(negedge sample_a);
            #1;
            if (display_b !== 4'b0011) $fatal(1,"phase 3 lights %b",display_b);
            @(posedge sample_a);
            #1;
            if ({panel_lamp,load_lamp,hard_stop_lamp} !== 3'b110)
                $fatal(1,"panel lights %b",{panel_lamp,load_lamp,hard_stop_lamp});
            @(negedge clk);
            channel_load;
            if (!issued || {fault,error,hard_stop} !== 3'b000)
                $fatal(1,"CCU or channel failed");
        end
        $display("PASS power-on IPL and panel restart");
        $finish;
    end
    always @(posedge clk) begin
        ack <= ~ack;
        if (load_button) begin
            copied <= 0;
            issued <= 0;
        end else if (req && ack) begin
            if (dut.fetching && dut.op !== rd) $fatal(1,"OP mismatch %h %h",dut.op,rd);
            if (bootstrap) begin
                if (addr !== (copied & ~1) || be !== (copied[0] ? 2'b01 : 2'b10) ||
                    (copied[0] ? wd[7:0] : wd[15:8]) !== (copied[0] ? expected[copied/2][7:0] : expected[copied/2][15:8]))
                    $fatal(1,"copy %d got %h %b %h",copied,addr,be,wd);
                copied <= copied+1;
            end
            if (be[1]) mem[addr[16:1]][15:8] <= wd[15:8];
            if (be[0]) mem[addr[16:1]][7:0] <= wd[7:0];
        end
        if (retire && !load_button) issued <= issued+1;
    end
    initial #5000000 $fatal(1,"timeout pc %h issued %d %b %b %b %b %d",pc,issued,reset,ipl1,ipl2,bootstrap,copied);
endmodule
