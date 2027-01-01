`timescale 1ns/1ps
module datapath_tb;
    // Drive the C-sheet boundary directly until the final timed test.
    reg [4:0] address=0;
    reg wr_n=1, gate_y=1, set_lar=0, gate_lar=0;
    reg [17:0] adbus=0;
    reg gate_tar=0, set_tar=0, set_sar=0;
    reg [15:0] sense=0, force_a=0;
    wire [2:0] force_ap=0;
    wire complement_ap1_n=1, block_sdr=1;
    wire [2:0] sp, sdr_p, b_check_pins;
    wire [1:0] op_ok;
    wire [1:0] sense_parity = {~^sense[15:8], ~^sense[7:0]};
    reg [2:0] set_sdr=0;
    reg [1:0] gate_z=0;
    // CF003 parity injection is inactive in these data-path tests.
    wire [1:0] sdr_parity_to_a=0;
    reg set_op=0, capture=0, gate_sar=1, complement_a=0, shift_right=0;
    reg [6:0] gate_sdr=0;
    reg shift_0=0, shift_1=0, force_one=0, force_two=0;
    reg [2:0] alu_and=0, alu_or=0, alu_add=7, latch_z=0;
    reg carry_in=0, exclusive_or_all=0, cross_lo_hi=0, cross_hi_lo=0;
    wire [17:0] a, b, z, y, sar, tar, lar, sdr;
    wire [15:0] op;
    wire [2:0] zero, carry_hold, check_error, b_parity;
    wire [6:0] carry;

    reg timed=0, osc=0, reset=1, test_reset=0, write_gate=0;
    wire [4:0] held;
    wire t0, write_n, set_ab_n;
    wire [2:0] t23;
    cc_timing_sheets #(.RING_SEED(1'b0)) clock_cards (
        .osc_8mhz(osc), .fet_memory(1'b1), .gate_display_a_n(1'b1),
        .load_store_n(1'b1), .panel_store_n(1'b1), .reset(reset),
        .ls_select_1357_n(~address[0]), .ls_select_2367_n(~address[1]),
        .ls_select_4567_n(~address[2]), .ls_group_24_n(~address[3]),
        .ls_group_34_n(~address[4]), .gate_ls_write(write_gate),
        .start_in(1'b0), .start_out(1'b1), .card_test_reset(test_reset),
        .latched_store_n(1'b1), .clock_step(1'b0), .two_cycle_n(1'b1),
        .preempt(1'b0), .allow_instruction(1'b1), .go_maintenance(1'b0),
        .mask_level5_n(1'b1), .level5_next_n(1'b1), .phase_a_sample_n(1'b1),
        .program_stop_n(1'b1), .hard_stop_n(1'b1), .set_io_check(1'b0),
        .cc006_w168(held[4]), .cc006_w156(held[3]), .cc006_w103(held[2]),
        .cc006_w117(held[1]), .cc006_w131(held[0]), .cc006_w149(write_n),
        .cc006_w181(t0), .cc006_w212(t23[2]), .cc006_w213(t23[1]),
        .cc006_w214(t23[0]), .cc007_w415(set_ab_n));
    wire [4:0] ls_address = timed ? held : address;
    wire write_ls_n = timed ? write_n : wr_n;
    wire set_ab = timed ? ~set_ab_n : capture;
    wire [2:0] set_z = timed ? t23 : latch_z;
    wire [1:0] z_byte_p_n;
    wire sdr_x7_n;
    ald_datapath dut (.bad_address(1'b0), .force_a_error(1'b0), .force_z_error(1'b0), .force_b(8'b0), .*);
    initial begin
        wait(timed);
        forever #62.5 osc=~osc;
    end

    task operands(input [17:0] first, second);
        begin
            adbus=first;
            #1 set_sar=1;
            #1 set_sar=0;
            #1 adbus=second;
            #1 capture=1;
            #1 capture=0;
            #1;
            if (a !== first || b !== second || dut.b0 !== second || dut.b1 !== second)
                $fatal(1,"operands %h,%h read %h,%h",first,second,a,b);
        end
    endtask
    task result(input [17:0] want);
        begin
            #1 latch_z=7;
            #1 latch_z=0;
            #1;
            if (check_error !== 0 || b_check_pins !== 3'b011 ||
                dut.zp_n !== {^want[17:16],^want[15:8],^want[7:0]})
                $fatal(1,"A %h B %h Z %h ALU error %b B checks %b Z parity %b",
                       a,b,z,check_error,b_check_pins,dut.zp_n);
            if (z !== want || zero !== {~|want[17:16],~|want[15:8],~|want[7:0]})
                $fatal(1,"A=%h B=%h cin=%b result %h zero %b expected %h",a,b,carry_in,z,zero,want);
        end
    endtask

    integer tests=0;
    task arithmetic(input [17:0] left, right, input cin);
        reg [18:0] sum;
        reg [17:0] c;
        integer bit_no;
        begin
            operands(left,right);
            carry_in=cin;
            sum={1'b0,left}+{1'b0,right}+cin;
            result(sum[17:0]);
            // Independent ripple reference for all seven group boundaries.
            c=0;
            for (bit_no=0;bit_no<18;bit_no=bit_no+1)
                c[bit_no]=(left[bit_no]&right[bit_no]) |
                    ((left[bit_no]^right[bit_no]) & (bit_no ? c[bit_no-1] : cin));
            if (carry !== {c[2],c[5],c[7],c[10],c[13],c[15],c[17]} ||
                carry_hold !== {c[17],c[15],c[7]})
                $fatal(1,"carry %b hold %b expected %h",carry,carry_hold,c);
            carry_in=0;
            complement_a=1;
            capture=1;
            #1 capture=0;
            carry_in=1;
            result(right-left);
            carry_in=0;
            // CA004 uses direct A for XOR. The XNOR tap enters
            // the third low-true input of each Z selector.
            complement_a=0;
            capture=1;
            #1 capture=0;
            alu_add=0;
            alu_and=7;
            alu_or=7;
            exclusive_or_all=1;
            result(left^right);
            exclusive_or_all=0;
            complement_a=1;
            capture=1;
            #1 capture=0;
            alu_or=0;
            result(left&right);
            alu_and=0;
            alu_or=7;
            result(left|right);
            alu_or=0;
            alu_add=7;
            complement_a=0;
            tests=tests+1;
        end
    endtask

    task transfer(input [17:0] word);
        begin
            operands(0,word);
            result(word);
            gate_z=3;
            set_sdr=7;
            set_op=1;
            set_tar=1;
            #1;
            set_tar=0;
            set_sdr=0;
            set_op=0;
            gate_z=0;
            adbus=~word;
            gate_tar=1;
            #1 set_sar=1;
            #1 set_sar=0;
            #1 set_lar=1;
            #1 set_lar=0;
            gate_lar=1;
            #1;
            if (tar !== word || y !== word || sar !== word || lar !== word ||
                sdr !== word || op !== word[15:0])
                $fatal(1,"word %h TAR %h Y %h SAR %h LAR %h SDR %h OP %h",word,tar,y,sar,lar,sdr,op);
            gate_tar=0;
            gate_lar=0;
            gate_sar=0;
            gate_sdr=7'h7f;
            capture=1;
            #1;
            if (a !== word) $fatal(1,"SDR to A %h want %h",a,word);
            gate_sdr=0;
            shift_right=1;
            shift_0=word[16];
            shift_1=word[8];
            #1;
            if (a !== (word>>1)) $fatal(1,"shift %h from %h",a,word);
            capture=0;
            shift_right=0;
            gate_sar=1;
        end
    endtask

    reg [17:0] expected [0:31];
    reg [17:0] pattern;
    integer i;
    initial begin
        if ($test$plusargs("wave")) begin
            $dumpfile("build/ald/datapath.vcd");
            $dumpvars(1,datapath_tb,dut);
        end
        arithmetic(0,0,0);
        for (i=0;i<18;i=i+1) begin
            pattern=18'b1 << i;
            arithmetic(pattern-1'b1,0,1);
            arithmetic(pattern,pattern,0);
            transfer(pattern);
            transfer(~pattern);
        end
        arithmetic(18'h3ffff,0,1);
        for (i=0;i<256;i=i+1) arithmetic($random,$random,i[0]);
        $display("PASS %0d sets of arithmetic/logic, group carries and register transfers",tests);

        // Write different values before reading any back, so aliases fail.
        for (i=0;i<32;i=i+1) begin
            address=i[4:0];
            expected[i]={i[4:0],~i[4:0],i[2:0],i[4:0]};
            operands(0,expected[i]);
            result(expected[i]);
            wr_n=0;
            #1 wr_n=1;
        end
        gate_y=0;
        for (i=0;i<32;i=i+1) begin
            address=i[4:0];
            #1 capture=1;
            #1 capture=0;
            #1;
            if (b_parity !== {~^b[17:16],~^b[15:8],~^b[7:0]})
                $fatal(1,"LS parity %b for %h",b_parity,b);
            if (b !== expected[i]) $fatal(1,"LS %0d got %h expected %h",i,b,expected[i]);
        end
        // Walk every storage cell in both polarities through the actual Z path.
        for (i=0;i<32*36;i=i+1) begin
            address=i/36;
            pattern=18'b1 << (i%18);
            if ((i%36)>=18) pattern=~pattern;
            gate_y=1;
            operands(0,pattern);
            result(pattern);
            wr_n=0;
            #1 wr_n=1;
            gate_y=0;
            #1 capture=1;
            #1 capture=0;
            #1;
            if (b !== pattern || b_parity !== {~^b[17:16],~^b[15:8],~^b[7:0]})
                $fatal(1,"LS bit walk %d address %d B %h parity %b",i,address,b,b_parity);
        end
        // Restore the neighbor used by the timed test.
        gate_y=1;
        address=18;
        operands(0,expected[18]);
        result(expected[18]);
        wr_n=0;
        #1 wr_n=1;
        $display("PASS all 32 local store addresses, walking ones/zeros and odd parity");
        gate_y=1;
        operands(0,18'h1abcd);
        cross_hi_lo=1;
        cross_lo_hi=1;
        result(18'h1cdab);
        cross_hi_lo=0;
        cross_lo_hi=0;
        sense=16'hbad5;
        set_op=1;
        set_sdr=2;
        #1;
        set_sdr=1;
        sense=16'h1234;
        set_op=0;
        #1;
        set_sdr=0;
        sense=0;
        if (sdr[15:0] !== 16'hba34 || op !== 16'hbad5)
            $fatal(1,"sense / OP hold %h %h",sdr,op);
        gate_sar=0;
        gate_sdr=7'b0000111;
        capture=1;
        #1;
        if (a !== 18'h34) $fatal(1,"immediate %h",a);
        gate_sdr=0;
        force_a=16'h8040;
        force_one=1;
        force_two=1;
        #1;
        if (a !== 18'h8043) $fatal(1,"forced A %h",a);
        capture=0;
        force_a=0;
        force_one=0;
        force_two=0;
        $display("PASS byte crossing, partial SDR writes, immediate and constants");

        // Drive CC006 and CC007 directly. Hold Y stable while the ring starts.
        address=17;
        adbus=18'h2a55a;
        timed=1;
        #1 test_reset=1;
        #25 test_reset=0;
        repeat (34) @(osc);
        #1 reset=0;
        @(posedge t0);
        #1;
        if (set_ab !== 1 || set_z !== 0 || held !== 17 || b !== adbus)
            $fatal(1,"T0 A/B %b Z %b addr %h B %h",set_ab,set_z,held,b);
        write_gate=1;
        @(osc); #1;
        address=18;
        @(osc); #1;
        if (set_ab !== 0 || set_z !== 7 || held !== 17 || z !== adbus)
            $fatal(1,"T2 writeback %h %h",held,z);
        @(osc); #1;
        if (write_ls_n !== 0 || held !== 17) $fatal(1,"T3 write strobe");
        write_gate=0;
        gate_y=0;
        @(osc); #1;
        if (held !== 18 || b !== expected[18]) $fatal(1,"T0 neighbor %h %h",held,b);
        address=17;
        @(posedge t0); #1;
        if (b !== adbus) $fatal(1,"CC006 write failed %h expected %h",b,adbus);
        $display("PASS CC006/CC007 T0-T1 operands, T2-T3 Z and T3 write/readback");
        $finish;
    end
    initial #100000 $fatal(1,"datapath timeout");
endmodule
