`timescale 1ns/1ps

module cc_timing_sheets_tb;
    reg oscillator = 0;
    reg card_test_reset = 0;
    reg reset = 1;
    always #62.5 oscillator = ~oscillator;

    wire t0, t1, t2, t3_n;
    wire a, b_n, c, d, wrapped_i1;
    reg load_store_n = 1, two_cycle_n = 1, panel_store_n = 1;
    reg allow_instruction = 1, program_stop_n = 1, hard_stop_n = 1;
    reg [4:0] ls_address = 0;
    reg write_gate = 0;
    reg latched_store_n = 1;
    integer read_count = 0, store_count = 0;
    realtime call_start;

    cc_timing_sheets #(.RING_SEED(1'b0)) dut (
        .osc_8mhz(oscillator), .fet_memory(1'b1), .gate_display_a_n(1'b1),
        .load_store_n(load_store_n), .panel_store_n(panel_store_n), .reset(reset),
        .ls_select_1357_n(~ls_address[0]), .ls_select_2367_n(~ls_address[1]), .ls_select_4567_n(~ls_address[2]),
        .ls_group_24_n(~ls_address[3]), .ls_group_34_n(~ls_address[4]), .gate_ls_write(write_gate),
        .start_in(1'b0), .start_out(1'b1), .card_test_reset(card_test_reset),
        .latched_store_n(latched_store_n), .clock_step(1'b0), .two_cycle_n(two_cycle_n),
        .preempt(1'b0), .allow_instruction(allow_instruction), .go_maintenance(1'b0),
        .mask_level5_n(1'b1), .level5_next_n(1'b1), .phase_a_sample_n(1'b1),
        .program_stop_n(program_stop_n), .hard_stop_n(hard_stop_n), .set_io_check(1'b0),
        .cc001_w104(a), .cc001_w114(b_n), .cc001_w120(c), .cc001_w318(d),
        .cc004_w503(wrapped_i1), .cc006_w181(t0), .cc006_w143(t1), .cc006_w219(t2), .cc006_w188(t3_n)
    );

    reg advance_cycle = 0;
    reg sample_delayed = 0;
    reg go_instruction = 0;
    wire i1, i1_delayed_n;
    cc004 cycle_counter (
        .w2(1'b0), .w11(advance_cycle), .w20(sample_delayed),
        .w29(1'b1), .w38(go_instruction), .w47(~go_instruction), .w56(1'b0),
        .w65(1'b1), .w74(1'b1), .w83(1'b1),
        .w503(i1), .w213(i1_delayed_n)
    );

    initial begin
        // Prime both PH stages with an idle cycle and then start I1.
        #2 advance_cycle = 1;
        #2 advance_cycle = 0;
        #2 sample_delayed = 1;
        #2 sample_delayed = 0;
        if ({i1, i1_delayed_n} !== 2'b01)
            $fatal(1, "CC004 failed to capture idle");
        #2 go_instruction = 1;
        advance_cycle = 1;
        #2 advance_cycle = 0;
        if ({i1, i1_delayed_n} !== 2'b11)
            $fatal(1, "CC004 delayed I1 changed outside A.T2");
        #123 sample_delayed = 1;
        #1;
        if ({i1, i1_delayed_n} !== 2'b10)
            $fatal(1, "CC004 delayed I1 did not follow A.T2");
        sample_delayed = 0;
        $display("CC004 I1 and A.T2-gated delayed I1 checked");
    end
    // The test drives instruction length and priority at the CC boundary.
    // The five cycle bits below come directly from the physical PH outputs.
    localparam [4:0] IDLE=0, I1=16, I2=8, I3=4, CS1=2, CS2=1;
    wire [4:0] cycle = {wrapped_i1, dut.cc004_w409, dut.cc004_w431,
                        dut.cc004_w338, dut.cc005_w111};
    wire [4:0] delayed = ~{dut.cc004_w213, dut.cc004_w515, dut.cc004_w547,
                           dut.cc004_w443, dut.cc005_w213};
    wire [3:0] abcd = {a, ~b_n, c, d};
    wire [3:0] phase = {t0, t1, t2, ~t3_n};
    wire [4:0] ls_held = {dut.cc006_w168, dut.cc006_w156, dut.cc006_w103,
                           dut.cc006_w117, dut.cc006_w131};
    wire write_ls = ~dut.cc006_w149;
    wire read_write_call = ~dut.cc007_w542;
    wire [1:0] errors = ~{dut.cc005_w220, dut.cc005_w304};
    integer trace_file, count = 0;
    always @(posedge read_write_call) call_start = $realtime;
    always @(negedge read_write_call)
        if (count > 0 && $realtime - call_start != 250.0)
            $fatal(1,"CC007 call width %0.1f ns", $realtime-call_start);
    reg [4:0] previous = I1;
    reg [4:0] expected_address = 0;

    // Sample one ns after every oscillator transition. Index 0 is A.T0.
    task check_cycle(input [4:0] expected);
        integer tick;
        reg [3:0] want_abcd, want_phase;
        begin
            for (tick=0; tick<16; tick=tick+1) begin
                @(oscillator);
                #1;
                want_abcd = 4'b1000 >> (tick / 4);
                want_phase = 4'b1000 >> (tick % 4);
                if (abcd !== want_abcd || phase !== want_phase)
                    $fatal(1, "%t ABCD/T %b/%b expected %b/%b",
                           $realtime, abcd, phase, want_abcd, want_phase);
                if ({dut.cc008_w150,dut.cc008_w163} !== {tick==0,tick==2})
                    $fatal(1, "%t DA.T0 / A.T2 strobes", $realtime);
                if (cycle !== expected || delayed !== (tick<2 ? previous : expected))
                    $fatal(1, "%t cycle %b delayed %b expected %b after %b",
                           $realtime, cycle, delayed, expected, previous);
                // MLM 7-250. The phase ring keeps reading on A even in IDLE.
                if (read_write_call !== (tick<4 || (!latched_store_n && tick>=8 && tick<12)))
                    $fatal(1,"CC007 call at cycle %0d tick %0d",count,tick);
                if (tick==0 && read_write_call) read_count = read_count+1;
                if (tick==8 && read_write_call) store_count = store_count+1;
                if (errors !== 0)
                    $fatal(1, "%t CC005 clock/cycle errors %b", $realtime, errors);
                if ({dut.cc008_w131, ~dut.cc008_w169, ~dut.cc008_w244} !==
                    {|expected[4:2], |expected[1:0], |expected})
                    $fatal(1, "%t CC008 instruction/steal/useful gates", $realtime);
                if ({~dut.cc002_w117, ~dut.cc002_w159, ~dut.cc002_w124} !==
                    ((expected==I1) ? want_abcd[2:0] : 3'b000))
                    $fatal(1, "%t CC002 I1 phase gates", $realtime);
                if ({~dut.cc003_w131, ~dut.cc003_w124, ~dut.cc003_w117,
                     ~dut.cc003_w110} !== ((tick>=10 && tick<14) ? expected[4:1] : 4'b0))
                    $fatal(1, "%t CC003 delayed CD gates", $realtime);

                // CC006 captures the selection at T0. Change the inputs at
                // T1 to check retention until the following T0 sample.
                if (tick%4==0) expected_address = ls_address;
                if (ls_held !== expected_address || write_ls !== (write_gate && tick%4==3))
                    $fatal(1, "%t LS address %h expected %h write %b",
                           $realtime, ls_held, expected_address, write_ls);
                if (trace_file)
                    $fdisplay(trace_file,"%0.1f,%b,%b,%b,%b,%b,%b,%b,%b,%b,%b",
                              $realtime, abcd, phase, cycle, delayed, dut.cc008_w150,
                              dut.cc008_w163, ls_held, write_ls, read_write_call, errors);
                if (tick%4==1) ls_address = ls_address+1'b1;
            end
            count = count+1;
            previous = expected;
        end
    endtask

    initial begin
        if ($test$plusargs("wave")) begin
            trace_file = $fopen("build/ald/clock.csv","w");
            if (!trace_file) $fatal(1,"cannot write clock.csv");
            $fdisplay(trace_file,"ns,ABCD,T0123,I123_CS12,delayed,DA_T0,A_T2,LS,write_LS,call,errors");
            $dumpfile("build/ald/clock.vcd");
            $dumpvars(0,cc_timing_sheets_tb);
        end
        #1 card_test_reset = 1;
        #25 card_test_reset = 0;
        // Two full ABCD revolutions prime CC004 and its delayed stages.
        repeat (34) @(oscillator);
        #1 reset = 0;
        repeat (16) check_cycle(I1);

        write_gate = 1;
        two_cycle_n = 0;
        repeat (4) begin
            check_cycle(I2);
            check_cycle(I1);
        end
        two_cycle_n = 1;
        load_store_n = 0;
        repeat (4) begin
            latched_store_n = 0;
            check_cycle(I2);
            check_cycle(I3);
            latched_store_n = 1;
            check_cycle(I1);
        end
        load_store_n = 1;
        write_gate = 0;
        program_stop_n = 0;
        repeat (3) check_cycle(IDLE);
        program_stop_n = 1;
        check_cycle(I1);
        hard_stop_n = 0;
        repeat (3) check_cycle(IDLE);
        hard_stop_n = 1;
        check_cycle(I1);

        allow_instruction = 0;
        repeat (3) check_cycle(CS1);
        panel_store_n = 0;
        repeat (3) begin
            check_cycle(CS2);
            check_cycle(CS1);
        end
        panel_store_n = 1;
        allow_instruction = 1;
        repeat (3) check_cycle(I1);
        if (trace_file) $fclose(trace_file);
        if (read_count != 56 || store_count != 8) $fatal(1,"storage call count");
        $display("PASS CC007 %0d A reads and %0d C writes, 250 ns each",read_count,store_count);
        $display("PASS CC001-008 %0d cycles, %0d phases, I1/I2/I3, stop/restart, CS1/CS2, LS",count,count*16);
        $finish;
    end
    initial #100000 $fatal(1,"clock bench timeout");
endmodule
