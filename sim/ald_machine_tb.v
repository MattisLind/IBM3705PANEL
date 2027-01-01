`timescale 1ns/1ps
module ald_machine_tb;
    parameter realtime SAMPLE_NS=3.0;
    reg osc_8mhz=0, reset=0, test_reset=0;
    always #62.5 osc_8mhz=~osc_8mhz;
    wire machine_check, hard_stop, address_error;
    wire [15:0] op, write_data, sense;
    wire [1:0] write_parity, read_parity;
    wire [17:0] sar;
    wire [17:1] frame_address;
    wire [2:0] cycle;
    wire [3:0] abcd, phase;
    wire frame_call, frame_mem_reset, frame_store_new;
    ald_machine #(.SAMPLE_NS(SAMPLE_NS)) dut(.cmd_valid(1'b0), .cmd(8'b0), .count(16'b0), .data_valid(1'b0),
        .data(8'b0), .response_ready(1'b0), .channel_clk(), .cmd_ready(), .data_ready(),
        .response_valid(), .response(), .adapter_error(), .program_stop_n(1'b1),
        .power_reset(1'b0), .load_button(1'b0), .sample_a(1'b0), .sample_b(1'b0),
        .panel_reset(), .bootstrap(), .loaded(), .ipl1(), .ipl2(), .*);

    `include "sim/ald_machine_helpers.vh"

    task automatic expect_store(input [17:0] addr, input [15:0] data);
        if (sar !== addr || {frame_address,1'b0} !== {addr[17:1],1'b0} ||
            dut.ram.words[addr[17:1]] !== packed_word(data))
            $fatal(1,"store SAR %h expected %h data %h",sar,addr,data);
    endtask
    reg [17:0] response, expected_pc=18'h10000;
    integer fetches=0;
    integer n, trace_file=0, reads=0, writes=0, loops=0;
    reg bad_op, bad_operand;
    initial begin
        bad_op=$test$plusargs("bad_instruction");
        bad_operand=$test$plusargs("bad_operand");
        if ($test$plusargs("wave")) begin
            $dumpfile("build/ald/machine.vcd");
            $dumpvars(1,ald_machine_tb,dut,dut.cpu,dut.ram);
            trace_file=$fopen("build/ald/machine.csv","w");
            if (!trace_file) $fatal(1,"cannot write machine.csv");
            $fdisplay(trace_file,"ns,cycle,SAR,store,data,parity");
        end
        put('h102,'h5aa5);
        put('h104,'h9bd1);
        put('h106,'habcd);
        put('h10000,'h4102); // R1 <- 1ABCD via R4
        put('h10002,'h2181); // store halfword via R2
        put('h10004,'h2980); // low byte to even location
        put('h10006,'h2881); // high byte to odd location
        put('h10008,'h2101); // R1 <- CDAB
        put('h1000a,'h4182); // store fullword, clearing extension
        put('h1000c,'h4102); // read it back
        put('h1000e,'h9101); // increment, store and reload
        put('h10010,'h2181);
        put('h10012,'h2188); // overwrite R1 from R2 before reload
        put('h10014,'h2101);
        put('h10016,'ha80b); // branch to 1000E
        if (bad_op) dut.ram.words['h8000][17]=~dut.ram.words['h8000][17];
        if (bad_operand) dut.ram.words['h82][16]=~dut.ram.words['h82][16];

        #1 reset=1; test_reset=1;
        #25 test_reset=0;
        repeat (32) @(osc_8mhz);
        #1 reset=0;
        repeat (2) @(osc_8mhz);
        #1 force dut.cpu.data.z_n=~18'h10000;
        force dut.cpu.data.set_tar=1;
        #1 release dut.cpu.data.set_tar;
        #1 release dut.cpu.data.z_n;
        for (n=0;n<8;n=n+1) seed(n,18'h100+n);
        seed(0,18'h10000);
        forever begin
            @(osc_8mhz); #(SAMPLE_NS+1.0);
            if (address_error !== 0) $fatal(1,"frame out of bounds %h",frame_address);
            if (bad_op || bad_operand) begin
                if (machine_check && hard_stop) begin
                    if (writes || dut.cpu.checks.sheet_ck006.captured !==
                        (bad_op ? (17'b1<<10) : (17'b1<<16)))
                        $fatal(1,"unexpected CK006 status %h",dut.cpu.checks.sheet_ck006.captured);
                    $display("PASS persistent RAM parity fault, CK006 %h and hard stop",dut.cpu.checks.sheet_ck006.captured);
                    $finish;
                end
            end else if ({machine_check,hard_stop} !== 0)
                $fatal(1,"unexpected check at %h status %h",sar,dut.cpu.checks.sheet_ck006.captured);
            if (phase==8 && frame_call) begin
                if (trace_file)
                    $fdisplay(trace_file,"%0.1f,%b,%h,%b,%h,%b",$realtime,cycle,sar,
                        frame_store_new,frame_store_new ? write_data : sense,
                        frame_store_new ? write_parity : read_parity);
                if (frame_store_new) begin
                    if (abcd !== 2) $fatal(1,"write outside C");
                    case (writes)
                        0: expect_store('h102,'habcd);
                        1: expect_store('h102,'hcdcd);
                        2: expect_store('h103,'hcdab);
                        3: expect_store('h106,'hcdab);
                        4: expect_store('h104,'h9bd0);
                        default: expect_store('h102,'hcdac+loops);
                    endcase
                    writes=writes+1;
                end else begin
                    if (abcd !== 8 || ^sense === 1'bx)
                        $fatal(1,"bad read phase %h or uninitialized SAR %h",abcd,sar);
                    if (cycle==4) begin
                        if ({frame_address,1'b0} !== expected_pc || sar !== expected_pc)
                            $fatal(1,"fetch %0d at %h expected %h",fetches,sar,expected_pc);
                        fetches=fetches+1;
                        expected_pc = expected_pc=='h10016 ? 'h1000e : expected_pc+2;
                    end
                    response={read_parity,sense};
                    reads=reads+1;
                end
            end
            if ({read_parity,sense} !== response) $fatal(1,"read response changed during cycle");
            if (abcd==1 && phase==1 && !bad_op && !bad_operand) begin
                if (cycle==4 && op !== response[15:0]) $fatal(1,"OP capture %h",op);
                if (cycle==1 && op=='h4102 && read_ls(1) !== (reads==3 ? 18'h1abcd : 18'h0cdab))
                    $fatal(1,"fullword readback %h",read_ls(1));
                if (cycle==4 && op=='h2188 && read_ls(1) !== 18'h102)
                    $fatal(1,"destination not overwritten before load");
                if (cycle==4 && op=='ha80b) begin
                    loops=loops+1;
                    if (read_ls(0) !== 18'h1000e || sar !== 18'h1000e ||
                        read_ls(1) !== 18'hcdab+loops || reads != 17+loops*7 || writes != 5+loops || fetches != 7+5*loops)
                        $fatal(1,"loop %0d PC %h R1 %h reads %0d writes %0d",loops,read_ls(0),read_ls(1),reads,writes);
                    if (loops==3) begin
                        if (trace_file) $fclose(trace_file);
                        $display("PASS autonomous ALD loop, %0d reads, %0d writes, R1=%h",reads,writes,read_ls(1));
                        $finish;
                    end
                end
            end
        end
    end
    initial #50000 $fatal(1,"machine timeout");
endmodule
