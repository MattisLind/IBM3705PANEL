`timescale 1ns/1ps
// Each diagnostic builds a RAM image and independent expected transactions
// before reset release. After startup the scoreboard only observes the CCU.
module ald_program_tb;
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
    ald_machine #(.WORDS(131072)) dut(.cmd_valid(1'b0), .cmd(8'b0), .count(16'b0), .data_valid(1'b0),
        .data(8'b0), .response_ready(1'b0), .channel_clk(), .cmd_ready(), .data_ready(),
        .response_valid(), .response(), .adapter_error(), .program_stop_n(1'b1),
        .power_reset(1'b0), .load_button(1'b0), .sample_a(1'b0), .sample_b(1'b0),
        .panel_reset(), .bootstrap(), .loaded(), .ipl1(), .ipl2(), .*);
    `include "sim/ald_machine_helpers.vh"

    // Compile the test vectors into a cycle scoreboard. No opcode decode.
    localparam I1=4, I2=2, I3=1;
    localparam NZ=2'b10, ZERO=2'b01, CLEAR=2'b00;
    localparam [17:0] start=18'hfffc;
    reg [17:0] pc, initial_r[0:7], model[0:7];
    reg [2:0] cycles[0:127];
    reg [17:0] addr[0:127], expected[0:127][0:7];
    reg [15:0] ir[0:127], rd[0:127], wd[0:127];
    reg store[0:127];
    reg [1:0] flags[0:127];
    integer count=0, instructions=0, writes=0, n, j, trace_file=0;
    reg [127:0] suite;
    reg observed_store;
    reg [15:0] read_phases, write_phases;
    // Export only pre-reset state. No expected data, cycle or branch
    // decisions are supplied to the production RTL simulation.
    task automatic export_image;
        integer f, k;
        begin
            f=$fopen($sformatf("build/ald/compare/%0s.initial",suite),"w");
            if (!f) $fatal(1,"cannot write initial state");
            $fdisplay(f,"%0d",instructions);
            for (k=0;k<8;k=k+1) $fdisplay(f,"%h",initial_r[k]);
            for (k=0;k<131072;k=k+1)
                if (dut.ram.words[k] !== 18'bx)
                    $fdisplay(f,"%h %h",k[16:0],dut.ram.words[k][15:0]);
            $fclose(f);
        end
    endtask

    task automatic operand(input [2:0] kind, input [17:0] address, input [15:0] data,
                           input write_word, input [15:0] replacement);
        begin
            cycles[count]=kind;
            addr[count]=address;
            rd[count]=data;
            store[count]=write_word;
            wd[count]=replacement;
            if (kind!=I1) ir[count]=ir[count-1];
            count=count+1;
        end
    endtask
    task automatic fetch(input [15:0] word);
        begin
            if (pc[0] || (^dut.ram.words[pc[17:1]] !== 1'bx &&
                          dut.ram.words[pc[17:1]] !== packed_word(word)))
                $fatal(1,"conflicting image at PC %h",pc);
            put(pc,word);
            ir[count]=word;
            operand(I1,pc,word,0,0);
            pc=pc+2;
            instructions=instructions+1;
        end
    endtask
    task automatic result_state(input integer dst, input [17:0] value, input [1:0] cz);
        integer i;
        begin
            if (dst!=0) model[dst]=value;
            model[0]=pc;
            for (i=0;i<8;i=i+1) expected[count-1][i]=model[i];
            flags[count-1]=cz;
        end
    endtask
    task automatic rr(input [15:0] word, input integer dst, input [17:0] value, input [1:0] cz);
        begin
            fetch(word);
            result_state(dst,value,cz);
        end
    endtask
    task automatic jump(input [15:0] word, input [17:0] target, input [1:0] cz);
        begin
            fetch(word);
            pc=target;
            result_state(0,0,cz);
        end
    endtask

    reg [17:0] observed_address;
    reg [15:0] observed_write;
    integer tick;

    // D.T3 writes the destination. C and Z settle at the next A.T0.
    task automatic conditions(input integer i);
        begin
            if ((i==count-1 || cycles[i+1]==I1) &&
                {dut.cpu.carry_cond,dut.cpu.zero_cond}!==flags[i])
                $fatal(1,"OP %h CZ %b%b expected %b",ir[i],dut.cpu.carry_cond,dut.cpu.zero_cond,flags[i]);
            if (trace_file) $fdisplay(trace_file,"%b,%b",dut.cpu.carry_cond,dut.cpu.zero_cond);
        end
    endtask

    initial begin
        if (!$value$plusargs("suite=%s",suite)) $fatal(1,"missing +suite");
        if ($test$plusargs("wave")) begin
            if ($test$plusargs("compare"))
                $dumpfile($sformatf("build/ald/compare/%0s.ald.vcd",suite));
            else $dumpfile($sformatf("build/ald/program-%0s.vcd",suite));
            $dumpvars(1,ald_program_tb,dut,dut.cpu,dut.ram);
        end
        if ($test$plusargs("compare") || $test$plusargs("wave")) begin
            if ($test$plusargs("compare"))
                trace_file=$fopen($sformatf("build/ald/compare/%0s.ald.csv",suite),"w");
            else trace_file=$fopen($sformatf("build/ald/program-%0s.csv",suite),"w");
            if (!trace_file) $fatal(1,"cannot open trace");
            if ($test$plusargs("compare")) $fwrite(trace_file,"retire,read_phases,write_phases,");
            $fdisplay(trace_file,"cycle,SAR,read,store,write,OP,R0,R1,R2,R3,R4,R5,R6,R7,C,Z");
        end
        initial_r[0]=start;
        initial_r[1]='h00001;
        initial_r[2]='h3ffff;
        initial_r[3]='h10000;
        initial_r[4]='h00003;
        initial_r[5]='h00000;
        initial_r[6]='h20101;
        initial_r[7]='h080ff;
        if (suite=="memory") begin
            initial_r[2]='h1fffc;
            initial_r[4]='h2fffc;
            initial_r[6]='h02000;
        end
        if (suite=="return") initial_r[6]=18'h20100;
        pc=start;
        for (n=0;n<8;n=n+1) model[n]=initial_r[n];
        case (suite)
            "immediate": begin
                rr('h805a,1,'h5a01,NZ);  // LRI high
                rr('h81ff,1,'h5aff,NZ);  // LRI low
                rr('h9101,1,'h5b00,CLEAR);
                rr('ha101,1,'h5aff,CLEAR);
                rr('hb1ff,0,0,ZERO);     // CRI equal
                rr('hc1ff,1,'h5a00,ZERO);
                rr('hd1a5,1,'h5aa5,NZ);
                rr('he10f,1,'h5a05,NZ);
                rr('hf180,0,0,ZERO);     // TRM
                rr('h8100,1,'h5a00,ZERO);
            end
            "register": begin
                rr('h2588,5,'h3ffff,NZ); // LR
                rr('h1598,5,0,2'b11);    // AR, overflow and zero
                rr('h15a8,5,'h3ffff,NZ); // SR, borrow
                rr('h25b8,0,0,ZERO);     // CR
                rr('h4580,5,'h30003,NZ); // LHR preserves destination X
                rr('h4588,5,3,NZ);
                rr('h2580,5,'h0ffff,NZ); // LHR
                rr('h1590,5,0,2'b11);    // AHR
                rr('h15a0,5,'h0ffff,NZ); // SHR
                rr('h25b0,0,0,ZERO);     // CHR
            end
            "logic": begin
                rr('h3588,5,'h10000,NZ);
                rr('h45d8,5,'h10003,NZ); // OR
                rr('h65c8,5,'h30102,NZ); // XR
                rr('h65e8,5,'h20100,NZ); // NR
                rr('h45d0,5,'h20103,NZ); // OHR
                rr('h45c0,5,'h20100,NZ);
                rr('h75e0,5,'h20000,ZERO);
            end
            "shift": begin
                rr('h65f8,5,'h10080,NZ);
                rr('h55f8,5,'h08040,CLEAR);
                rr('h75f0,5,'h0407f,NZ);
                rr('h15f8,5,0,2'b11);
            end
            "branch": begin
                rr('h8101,1,1,NZ);
                jump('h8804,'h10000,NZ); // BZL fall through
                jump('h9804,'h10006,NZ); // BCL taken
                rr('h8100,1,0,ZERO);
                jump('h9804,'h1000a,ZERO);
                jump('h8804,'h10010,ZERO);
                jump('ha809,'h1000a,ZERO);
                jump('h8804,'h10010,ZERO);
            end
            "character": begin
                rr('h7108,1,'hff,NZ);  // LCR
                rr('h6118,1,'h17f,CLEAR);
                rr('h6128,1,'hff,CLEAR);
                rr('h7138,0,0,ZERO);
                rr('h6148,1,'h7f,NZ);
                rr('h6158,1,'hff,NZ);
                rr('h6168,1,'h80,NZ);
                rr('h7178,1,'h7f,NZ);
            end
            "count": begin
                rr('h8103,1,3,NZ);
                fetch('hb983); pc='hfffe; result_state(1,2,NZ);
                fetch('hb983); pc='hfffe; result_state(1,1,NZ);
                rr('hb983,1,0,NZ);
                rr('h8180,1,'h80,NZ);
                jump('hc904,'h10008,NZ);
                jump('hc984,'h1000a,NZ);
            end
            "link": begin
                rr('h8100,1,0,ZERO);
                fetch('hba01);
                put('h10000,'h0020);
                operand(I2,'h10000,'h0020,0,0);
                pc='h10020;
                result_state(2,'h10002,ZERO);
                fetch('h2540);
                put('h10022,'hdead); // BALR still makes an A read during I2
                operand(I2,'h10022,'hdead,0,0);
                pc='h10002;
                result_state(5,'h10022,ZERO);
                fetch('hbc22);
                put('h10004,'h1234);
                operand(I2,'h10004,'h1234,0,0);
                pc='h10006;
                result_state(4,'h21234,ZERO);
            end
            "counted": begin
                put('h20100,'hcafe);
                put('h20102,'h1357);
                rr('h8100,1,0,ZERO);
                fetch('h6110); // ICT low register byte from odd address
                operand(I2,'h20101,'hcafe,0,0);
                model[6]='h20102;
                result_state(1,'hfe,ZERO);
                fetch('h6130); // STCT low byte to even address
                operand(I2,'h20102,'h1357,1,'hfe57);
                result_state(6,'h20103,ZERO);
                fetch('h6010);
                operand(I2,'h20103,'hfe57,0,0);
                model[6]='h20104;
                result_state(1,'h57fe,ZERO);
            end
            "extension": begin
                // Exercise each X value as destination. The source X must
                // not affect either the result or the halfword indicators.
                rr('h3580,5,0,ZERO);
                rr('h4380,3,'h10003,NZ);
                rr('h2680,6,'h2ffff,NZ);
                rr('h5280,2,'h30000,ZERO);
                rr('h2280,2,'h30000,ZERO);
                rr('h6280,2,'h3ffff,NZ);
            end
            "return": begin
                rr('h8101,1,1,NZ);
                // Link crosses the 64 KiB boundary. R3 points to the
                // sequential address, so I2 and the following I1 overlap.
                fetch('h3540);
                operand(I2,'h10000,'h6540,0,0);
                pc='h10000;
                result_state(5,'h10000,NZ);
                fetch('h6540);
                put('h10002,'h1234);
                operand(I2,'h10002,'h1234,0,0);
                pc='h20100;
                result_state(5,'h10002,NZ);
                rr('h4580,5,'h10003,NZ);
            end
            "lanes": begin
                put('h20100,'h1234);
                put('h20102,'h5678);
                rr('h8101,1,1,NZ);
                fetch('h6f80); // STC low to odd
                operand(I2,'h20101,'h1234,1,'h12ff);
                result_state(0,0,NZ);
                fetch('h6e81); // STC high to even
                operand(I2,'h20102,'h5678,1,'h8078);
                result_state(0,0,NZ);
                fetch('h6981); // STC low to even
                operand(I2,'h20102,'h8078,1,'h0178);
                result_state(0,0,NZ);
                fetch('h6c80); // STC high to odd
                operand(I2,'h20101,'h12ff,1,'h1200);
                result_state(0,0,NZ);
            end
            "memory": begin
                put('h20000,'h80a5);
                put('h30000,'hffc3);
                put('h30002,'h0123);
                put('h2000,'hcafe);
                fetch('h2105); // LH
                operand(I2,'h20000,'h80a5,0,0);
                result_state(1,'h80a5,NZ);
                fetch('h6900); // IC
                operand(I2,'h2000,'hcafe,0,0);
                result_state(1,'h80ca,NZ);
                fetch('h6881); // STC
                operand(I2,'h2001,'hcafe,1,'hca80);
                result_state(0,0,NZ);
                fetch('h4106); // L
                operand(I2,'h30000,'hffc3,0,0);
                operand(I3,'h30002,'h0123,0,0);
                result_state(1,'h30123,NZ);
                fetch('h2185); // STH
                operand(I2,'h20000,'h80a5,1,'h0123);
                result_state(0,0,NZ);
                fetch('h6101); // LH
                operand(I2,'h2000,'hca80,0,0);
                result_state(1,'hca80,NZ);
                fetch('h4186); // ST
                operand(I2,'h30002,'h0123,1,'hca80);
                operand(I3,'h30000,'hffc3,1,'hffc0);
                result_state(0,0,NZ);
                fetch('h4106);
                operand(I2,'h30000,'hffc0,0,0);
                operand(I3,'h30002,'hca80,0,0);
                result_state(1,'h0ca80,NZ);
            end
            default: $fatal(1,"unknown suite %s",suite);
        endcase
        if (^dut.ram.words[pc[17:1]] === 1'bx) put(pc,'ha803);
        if ($test$plusargs("compare")) export_image();
        #1 reset=1; test_reset=1;
        #25 test_reset=0;
        repeat (32) @(osc_8mhz);
        #1 reset=0;
        repeat (2) @(osc_8mhz);
        #1 force dut.cpu.data.z_n=~start;
        force dut.cpu.data.set_tar=1;
        #1 release dut.cpu.data.set_tar;
        #1 release dut.cpu.data.z_n;
        for (j=0;j<8;j=j+1) seed(j,initial_r[j]);
        if ($test$plusargs("compare")) begin
            // Match the RTL LOAD state for the active level only.
            dut.cpu.sheet_cz004.AA.held=0;
            dut.cpu.sheet_cz005.AB.held=0;
        end

        for (n=0;n<count;n=n+1) begin
            observed_write=0;
            observed_store=0;
            for (tick=0;tick<16;tick=tick+1) begin
                @(osc_8mhz); #4;
                if ({hard_stop,machine_check,address_error}!==0)
                    $fatal(1,"cycle %0d %h phase %h%h CK006 %h",n,ir[n],abcd,phase,dut.cpu.checks.sheet_ck006.captured);
                if (cycle!==cycles[n]) $fatal(1,"cycle %0d OP %h expected %b got %b",n,ir[n],cycles[n],cycle);
                if (abcd!==(4'b1000>>(tick/4)) || phase!==(4'b1000>>(tick%4)))
                    $fatal(1,"bad phase in cycle %0d tick %0d",n,tick);
                if (tick==0) begin
                    if (n>0) conditions(n-1);
                    observed_address=sar;
                end
                // Chronological masks, A.T0 at the most significant bit.
                read_phases[15-tick]=frame_call && !frame_store_new;
                write_phases[15-tick]=frame_call && frame_store_new;
                if (phase==8) begin
                    if (frame_call !== (abcd==8 || (store[n] && abcd==2)))
                        $fatal(1,"unexpected call in cycle %0d",n);
                    if (frame_call && (sar!==addr[n] || frame_address!==addr[n][17:1] ||
                                       frame_store_new!==(abcd==2)))
                        $fatal(1,"cycle %0d SAR %h expected %h",n,sar,addr[n]);
                    if ({read_parity,sense} !== packed_word(rd[n]))
                        $fatal(1,"cycle %0d RAM %h expected %h",n,sense,rd[n]);
                    if (frame_call && frame_store_new) begin
                        if ({write_parity,write_data}!==packed_word(wd[n]) ||
                            dut.ram.words[frame_address]!==packed_word(wd[n]))
                            $fatal(1,"cycle %0d write %h expected %h",n,write_data,wd[n]);
                        observed_store=1;
                        observed_write=write_data;
                        writes=writes+1;
                    end
                end
            end
            if (op!==ir[n] || dut.cpu.last_cycle!==(n==count-1 || cycles[n+1]==I1))
                $fatal(1,"cycle %0d OP %h expected %h last %b",n,op,ir[n],dut.cpu.last_cycle);
            if (dut.cpu.last_cycle)
                for (j=0;j<8;j=j+1)
                    if (read_ls(j)!==expected[n][j])
                        $fatal(1,"cycle %0d OP %h R%0d %h expected %h",n,op,j,read_ls(j),expected[n][j]);
            if (trace_file && $test$plusargs("compare"))
                $fwrite(trace_file,"%b,%h,%h,",dut.cpu.last_cycle,read_phases,write_phases);
            if (trace_file)
                $fwrite(trace_file,"%b,%h,%h,%b,%h,%h,%h,%h,%h,%h,%h,%h,%h,%h,",
                    cycle,observed_address,sense,observed_store,observed_write,op,read_ls(0),read_ls(1),
                    read_ls(2),read_ls(3),read_ls(4),read_ls(5),read_ls(6),read_ls(7));
        end
        @(osc_8mhz); #4;
        conditions(count-1);
        if (sar!==pc || cycle!==I1 || {frame_call,frame_store_new,hard_stop,machine_check,address_error}!==5'b10000)
            $fatal(1,"final OP %h invalid next fetch %h",op,sar);
        if (trace_file) $fclose(trace_file);
        $display("PASS %0s, %0d instructions, %0d cycles, %0d writes",suite,instructions,count,writes);
        $finish;
    end
    initial #150000 $fatal(1,"program timeout");
endmodule
