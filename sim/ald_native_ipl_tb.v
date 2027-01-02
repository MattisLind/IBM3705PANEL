`timescale 1ns/1ps
// Only panel contacts, power, clocks and the host side of CA2 are driven.
module ald_native_ipl_tb;
    reg clk=0, por=0, test_reset=0, load=0, sample_a=1;
    always #62.5 clk=~clk;
    always #500 sample_a=~sample_a;
    wire reset, bootstrap, loaded, ipl1, ipl2;
    wire channel_clk, ready, data_ready, response_valid;
    wire [7:0] response;
    localparam [111:0] PAYLOAD=112'ha803_000e_11c8_800c_5144_5774_a803;
    reg cmd_valid=0, data_valid=0;
    // Delays are measured from CA2 handshakes, independent of CPU execution.
    reg delayed;
    integer command_wait, data_wait;
    reg [111:0] record;
    ald_machine #(.NATIVE_IPL(1)) dut (
        .osc_8mhz(clk), .test_reset(test_reset), .program_stop_n(1'b1),
        .power_reset(por), .load_button(load), .sample_a(sample_a), .sample_b(~sample_a),
        .reset(1'b0), .channel_clk(channel_clk), .panel_reset(reset), .bootstrap(bootstrap), .loaded(loaded),
        .ipl1(ipl1), .ipl2(ipl2), .cmd_ready(ready), .cmd_valid(cmd_valid),
        .cmd(8'h05), .count(16'd14), .data_valid(data_valid), .data_ready(data_ready),
        .data(record[111:104]), .response_ready(1'b1), .response_valid(response_valid),
        .response(response));

    integer run=0, copied, fetched, sent, written, control_reads, executed, trace_fd, io_fd, i;
    reg [15:0] ros [0:255];
    reg saw_loaded, recording=0;
    reg accepted, status_ok, booted;
    function [17:0] word_p(input [15:0] v);
        word_p={~^v[15:8],~^v[7:0],v};
    endfunction
    always @(posedge channel_clk) begin
        if (reset) begin
            copied=0; fetched=0; sent=0; written=0; control_reads=0; executed=0;
            saw_loaded=0; accepted=0; status_ok=0; booted=0;
            command_wait=0; data_wait=0;
            cmd_valid<=!delayed; data_valid<=0; record<=PAYLOAD;
        end else if (run>0) begin
            if ({dut.machine_check,dut.hard_stop,dut.address_error,dut.adapter_error} !== 4'b0)
                $fatal(1,"check at %h OP %h",dut.sar,dut.op);
            if (loaded && copied==512) saw_loaded=1;
            if (bootstrap && dut.frame_call && dut.frame_store_new && !dut.frame_mem_reset) begin
                if (copied>=512 || dut.cpu.cc004_w339!==0 || dut.sar!==copied[17:0] ||
                    dut.frame_address!==copied[17:1] ||
                    {dut.write_parity,dut.write_data}!==word_p(dut.write_data) ||
                    (copied[0] ? dut.write_data!==ros[copied>>1] :
                     dut.write_data[15:8]!==ros[copied>>1][15:8]))
                    $fatal(1,"bad ROS transfer %d SAR=%h data=%h",copied,dut.sar,dut.write_data);
                copied=copied+1;
            end
            if (dut.io_read || dut.io_write)
                $fdisplay(io_fd,"%0d,%0d,%05h,%b,%02h,%05h",run,$time,dut.sar,dut.io_write,
                          dut.io_port,dut.io_write ? dut.z : dut.io_data);
            if (ready && !accepted) begin
                if (command_wait==0 && fetched!=464)
                    $fatal(1,"unexpected channel enable after %d fetches",fetched);
                if (delayed && command_wait<64) begin
                    command_wait=command_wait+1;
                    if (command_wait==64) cmd_valid<=1;
                end
            end
            if (cmd_valid && ready) begin
                accepted=1;
                cmd_valid<=0;
                data_valid<=1;
            end
            if (data_ready && data_valid) begin
                sent=sent+1;
                record<=record<<8;
                if (sent==14) data_valid<=0;
                else if (delayed) begin
                    data_valid<=0;
                    data_wait=5+sent%7;
                end
            end else if (data_wait>0) begin
                data_wait=data_wait-1;
                if (data_wait==0) data_valid<=1;
            end
            if (dut.ack && dut.be==0) begin
                if (control_reads>=2 || dut.addr!==18'h1fa+2*control_reads ||
                    dut.ram_data!==(control_reads==0 ? 16'h8ff8 : 16'h0400))
                    $fatal(1,"bad control word %h at %h",dut.ram_data,dut.addr);
                control_reads=control_reads+1;
            end
            if (dut.commit) begin
                if (control_reads!=2 || written>=14 || dut.addr!==(18'h400+(written & ~1)) ||
                    dut.be!==(written[0] ? 2'b01 : 2'b10) ||
                    dut.wd[7:0]!==PAYLOAD[111-written*8 -: 8])
                    $fatal(1,"unexpected DMA byte %d at %h",written,dut.addr);
                written=written+1;
            end
            if (response_valid) begin
                if (!accepted || sent!=14 || written!=14 || response!==8'h0c || status_ok)
                    $fatal(1,"invalid channel completion %h",response);
                status_ok=1;
            end
        end
    end

    // Observe the settled I1.B latch. SAR still holds the instruction address.
    always @(clk) begin
        #5;
        if (recording && !reset && dut.abcd==4 && dut.phase==1 && dut.cycle==4) begin
            if (fetched==0) begin
                if (!saw_loaded || copied!=512 || {ipl1,ipl2,bootstrap}!==3'b010 ||
                    dut.sar!==18'h10 || dut.op!==16'h0082) $fatal(1,"bad first fetch %h %h",dut.sar,dut.op);
                for (i=0;i<256;i=i+1)
                    if (dut.ram.words[i]!==word_p(ros[i])) $fatal(1,"ROS mismatch %d",i);
            end
            fetched=fetched+1;
            $fdisplay(trace_fd,"%0d,%0d,%0d,%05h,%04h",run,fetched,$time,dut.sar,dut.op);
            if (dut.sar>=18'h400 && !booted) begin
                if (ipl2!==0 || dut.sar!==18'h404+2*executed ||
                    dut.op!==PAYLOAD[79-executed*16 -: 16])
                    $fatal(1,"bad record instruction %h %h",dut.sar,dut.op);
                if (executed==4) begin
                    if (status_ok) booted=1;
                end else executed=executed+1;
            end
        end
    end
    task press_load;
        begin
            @(negedge sample_a); #1 load=1;
            wait(reset===1);
            run=run+1;
            recording=1;
            if (run==2 && dut.ram.words[512]!==word_p(16'ha803))
                $fatal(1,"LOAD cleared the previous payload");
            repeat (3) @(negedge sample_a);
            #1 load=0;
            wait(reset===0);
            wait(booted);
            repeat (2) begin
                @(posedge channel_clk);
                while (dut.abcd!=4 || dut.cycle!=4) @(posedge channel_clk);
                #200;
                if (dut.sar!==18'h40c || dut.op!==16'ha803 || !dut.cpu.branch_met)
                    $fatal(1,"terminal branch failed");
            end
            for(i=0;i<7;i=i+1)
                if (dut.ram.words[512+i]!==word_p(PAYLOAD[111-i*16 -: 16]))
                    $fatal(1,"record mismatch at %d",i);
            recording=0;
            $display("PASS native LOAD %0d, 512 bytes, %0d fetches, status 0C, branch at 0040C",run,fetched);
        end
    endtask
    initial begin
        delayed=$test$plusargs("delayed");
        if (delayed) begin
            trace_fd=$fopen("build/ald/native-ipl-delayed.csv","w");
            io_fd=$fopen("build/ald/native-io-delayed.csv","w");
        end else begin
            trace_fd=$fopen("build/ald/native-ipl.csv","w");
            io_fd=$fopen("build/ald/native-io.csv","w");
        end
        if (!trace_fd || !io_fd) $fatal(1,"cannot open native traces");
        $fdisplay(trace_fd,"run,fetch,ns,pc,op");
        $fdisplay(io_fd,"run,ns,pc,write,port,value");
        $readmemh("build/ros.hex",ros);
        if ($test$plusargs("wave")) begin
            $dumpfile("build/ald/native-ipl.vcd");
            $dumpvars(1,ald_native_ipl_tb,dut,dut.cpu,dut.cpu.panel.load,dut.channel.adapter);
        end
        #1 test_reset=1; por=1;
        #25 test_reset=0;
        #4500 por=0;
        press_load;
        press_load;
        $fclose(trace_fd); $fclose(io_fd);
        $finish;
    end
    initial #4000000 $fatal(1,"timeout run=%d copied=%d fetched=%d SAR=%h OP=%h",
                            run,copied,fetched,dut.sar,dut.op);
endmodule
