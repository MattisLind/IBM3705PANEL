`timescale 1ns/1ps
// Independent RTL run of an ALD diagnostic image. The only stop condition
// supplied by the image is a number of retired instructions.
module rtl_program_tb;
    reg clk=0, load=1;
    always #5 clk=~clk;
    wire req, fault, hard_stop, io_req, retire, cycle_end, carry, zero;
    wire [17:0] addr, pc;
    wire [15:0] ir, wd;
    wire [1:0] be;
    wire [2:0] machine_cycle, level;
    wire [1:0] grp;
    reg [15:0] ram[0:131071];
    wire [15:0] rd=ram[addr[17:1]];
    // Optionally withhold one acknowledgement per request. A store can
    // have two consecutive requests without an intervening idle clock.
    reg stall=0, pending=0;
    wire ack=req && (!stall || pending);
    reg [35:0] held;
    ccu dut(.clk(clk), .load(load), .preload(1'b1),
        .timer_tick(1'b0), .bypass_ccu_check(1'b0),
        .irq1(1'b0), .irq2(1'b0), .irq3(1'b0),
        .req(req), .addr(addr), .be(be), .wd(wd), .ack(ack), .rd(rd),
        .io_req(io_req), .io_ack(1'b0), .io_in(18'd0), .inspect(3'd0),
        .retire(retire), .cycle_end(cycle_end), .pc(pc), .ir(ir),
        .level(level), .grp(grp), .machine_cycle(machine_cycle), .carry(carry), .zero(zero),
        .fault(fault), .hard_stop(hard_stop));

    reg [127:0] suite;
    integer image, trace_file, limit, i, status, done=0, clocks=0;
    reg [16:0] word_index;
    reg [15:0] data;
    reg [2:0] kind;
    reg [17:0] address;
    reg [15:0] original, bus_write;
    reg [1:0] enables;
    reg read_seen;
    integer read_edge, write_edge, waits;
    initial begin
        stall=$test$plusargs("stall");
        if (!$value$plusargs("suite=%s",suite)) $fatal(1,"missing +suite");
        if ($test$plusargs("wave")) begin
            $dumpfile($sformatf("build/ald/compare/%0s.rtl.vcd",suite));
            $dumpvars(1,rtl_program_tb,dut);
        end
        image=$fopen($sformatf("build/ald/compare/%0s.initial",suite),"r");
        if (stall)
            trace_file=$fopen($sformatf("build/ald/compare/%0s.stall.csv",suite),"w");
        else
            trace_file=$fopen($sformatf("build/ald/compare/%0s.rtl.csv",suite),"w");
        if (!image || !trace_file) $fatal(1,"missing image or trace path");
        $fdisplay(trace_file,"cycle,addr,before,read,be,wd,after,PC,OP,R0,R1,R2,R3,R4,R5,R6,R7,C,Z,retire,clocks,read_edge,write_edge,waits");
        @(negedge clk);
        if ($fscanf(image,"%d",limit)!=1 || limit<=0) $fatal(1,"bad instruction limit");
        for (i=0;i<8;i=i+1) begin
            if ($fscanf(image,"%h",dut.g[i])!=1) $fatal(1,"bad R%0d",i);
        end
        status=$fscanf(image,"%h %h",word_index,data);
        while (status==2) begin
            ram[word_index]=data;
            status=$fscanf(image,"%h %h",word_index,data);
        end
        if (!$feof(image)) $fatal(1,"malformed image");
        $fclose(image);
        if ({level,grp,carry,zero} !== {3'd1,2'd0,2'b00})
            $fatal(1,"invalid initial state");
        load=0;

        // Snapshot transactions before the edge. cycle_end, retire and
        // registers are observed after nonblocking assignments have settled.
        while (done<limit) begin
            @(posedge clk);
            if (clocks==0) begin
                kind=machine_cycle;
                read_seen=0;
                read_edge=0;
                write_edge=0;
                waits=0;
                enables=0;
                bus_write=0;
                if (req!==1) $fatal(1,"missing initial request at PC %h",pc);
                address=addr;
                original=rd;
            end
            clocks=clocks+1;
            if (machine_cycle!==kind || {level,grp,io_req,fault,hard_stop}!=={3'd1,2'd0,3'b0})
                $fatal(1,"unexpected state before instruction %0d, PC %h",done+1,pc);
            if (pending && (req!==1 || {addr,be,wd}!==held))
                $fatal(1,"unstable stalled transfer at PC %h",pc);
            if (req && !ack) begin
                held={addr,be,wd};
                waits=waits+1;
            end
            pending<=req && !ack;
            if (ack) begin
                if (addr!==address || addr[0]!==0 || ^{addr,be,rd}===1'bx)
                    $fatal(1,"invalid access %h BE %b PC %h",addr,be,pc);
                if (be==0) begin
                    if (read_seen || enables!=0) $fatal(1,"unexpected read");
                    read_seen=1;
                    read_edge=clocks;
                end else begin
                    if (enables!=0) $fatal(1,"duplicate write");
                    enables=be;
                    write_edge=clocks;
                    bus_write=wd;
                    if (be[1]) ram[addr[17:1]][15:8]<=wd[15:8];
                    if (be[0]) ram[addr[17:1]][7:0]<=wd[7:0];
                end
            end
            #1;
            if (pending && (retire || cycle_end))
                $fatal(1,"cycle completed during stall");
            if (retire && !cycle_end) $fatal(1,"retirement within cycle");
            if (cycle_end) begin
                $fdisplay(trace_file,"%0d,%h,%h,%b,%b,%h,%h,%h,%h,%h,%h,%h,%h,%h,%h,%h,%h,%b,%b,%b,%0d,%0d,%0d,%0d",
                    kind,address,original,read_seen,enables,bus_write,ram[address[17:1]],pc,ir,
                    dut.g[0],dut.g[1],dut.g[2],dut.g[3],dut.g[4],dut.g[5],dut.g[6],dut.g[7],
                    carry,zero,retire,clocks,read_edge,write_edge,waits);
                if (retire) done=done+1;
                clocks=0;
            end
        end
        $fclose(trace_file);
        $finish;
    end
    initial #100000 $fatal(1,"RTL timeout");
endmodule
