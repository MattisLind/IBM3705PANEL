`timescale 1ns/1ps
// Independent CCUs prevent one corrupt local store or latched fault
// contaminating the next case. Faults enter ahead of CK003.
module parity_trial #(parameter integer ID=0) (output reg done=0);
    reg osc=0, reset=0, test_reset=0;
    reg out78_n=1;
    reg check_reset=0, out79_n=1, start_cd_n=1;
    wire check, hard_stop, check_ipl;
    wire [3:0] abcd, phase;
    wire [2:0] cycle;
    reg next_word=0;
    wire [15:0] sense = ID==20 ? (next_word ? 16'h8120 : 16'h8110) :
                         ID==19 ? (next_word ? 16'h2101 : 16'h8180) :
                         ID==17 ? 16'h8100 :
                         ID==18 ? 16'h8140 : ID==16 ? 16'h8120 :
                         ID==14 ? 16'h8108 : ID==15 ? 16'h8180 :
                         cycle == 3'b010 ? 16'hbeef : 16'h2101;
    ald_execute #(.ENABLE_OUT78(ID>=16)) dut(.io_data(18'b0), .io_port(), .io_read(), .io_write(),
        .power_reset(1'b0), .load_button(1'b0), .sample_a(1'b0), .sample_b(1'b0),
        .panel_reset(), .bootstrap(), .loaded(), .ipl1(), .ipl2(),
        .read_parity({~^sense[15:8], ~^sense[7:0]}), .out78_n(out78_n),
                    .check_reset(check_reset), .out79_n(out79_n), .start_cd_n(start_cd_n),
                    .hard_stop(hard_stop), .check_ipl(check_ipl),
                    .osc_8mhz(osc), .reset(reset), .test_reset(test_reset),
                    .program_stop_n(1'b1), .sense(sense), .machine_check(check),
                    .abcd(abcd), .phase(phase), .cycle(cycle));
    always #62.5 osc=~osc;

    // Active-low local-store address and negative data, including odd parity.
    task automatic seed(input integer index, input [17:0] value);
        begin
            {dut.data.registers.sheet_df002.store[31-index],
             dut.data.registers.sheet_dg002.store[31-index],
             dut.data.registers.sheet_dh002.store[31-index],
             dut.data.registers.sheet_dj002.store[31-index],
             dut.data.registers.sheet_dk002.store[31-index],
             dut.data.registers.sheet_dl002.store[31-index],
             dut.data.registers.sheet_dm002.store[31-index]} =
              ~{~^value[17:16],value[17:16],~^value[15:8],value[15:8],~^value[7:0],value[7:0]};
        end
    endtask
    reg [16:0] expected;
    integer sample, tick;
    reg [2:0] inverted;
    reg [1:0] parity;
    reg prediction;
    initial begin
        #1 reset=1; test_reset=1;
        #25 test_reset=0;
        repeat (32) @(osc);
        #1 reset=0;
        repeat (2) @(osc);
        #1 force dut.data.z_n=~18'h100;
        force dut.data.set_tar=1;
        #1 release dut.data.set_tar;
        #1 release dut.data.z_n;
        seed(0,18'h100);
        seed(1,ID==17 ? 18'h100 : ID>=16 ? 0 : 18'h101);
        seed(2,18'h202);
        expected=0;
        // Each cycle has 16 ticks starting at A.T0. CK006 samples after the
        // indicated phase. Keep observing after capture to check lockout.
        case (ID)
            0: begin expected[10]=1; sample=10;  end // OP 0
            1: begin expected[15]=1; sample=10;  end // OP 1
            2: begin expected[11]=1; sample=27; end // SDR 0
            3: begin expected[16]=1; sample=27; end // SDR 1
            4: begin expected[5]=1;  sample=19; end // SAR X
            5: begin expected[9]=1;  sample=19; end // SAR 0
            6,14,15: begin expected[13]=1; sample=19; end // SAR 1
            7: begin expected[4]=1;  sample=16; end // B X
            8: begin expected[7]=1;  sample=16; end // B 0
            9: begin expected[1]=1;  sample=16; end // B 1
           10: begin expected[7]=1;  sample=19; end // ALU 0
           11: begin expected[1]=1;  sample=19; end // ALU 1
           12: begin expected[4]=1;  sample=19; end // A X
           16: begin expected=17'h92; sample=51; end // CK001 A
           17: begin expected=17'h90; sample=51; end // CK002 B
           18: begin expected=17'h92; sample=64; end // Z parity read back
           default: sample=99; // inhibited or outgoing storage parity only
        endcase
        for (tick=0; tick<(ID>=16 ? 66 : 32); tick=tick+1) begin
            @(osc); #3;
            if (ID>=16) begin
                // Clear command during A.T0, then allow one complete firing
                // sequence before loading a command from the real D.T3 Z bus.
                if (tick==0) begin
                    force dut.z=0;
                    #1 out78_n=0;
                    #1 out78_n=1;
                    #1 release dut.z;
                end
                if (tick==15 && ID==20) begin
                    out79_n=0;
                    #1 out79_n=1;
                    next_word=1;
                end
                if (tick==31) begin
                    out78_n=0;
                    #1 out78_n=1;
                    next_word=1;
                end
                if (dut.force_a_error !== (ID==16 && tick>=44 && tick<48) ||
                    dut.force_b !== (ID==17 && tick>=44 && tick<48 ? 8'h01 : 8'h00) ||
                    dut.force_z_error !== (ID==18 && tick>=46 && tick<50) ||
                    dut.force_store_error !== (ID==19 && tick>=48 && tick<64))
                    $fatal(1,"OUT 78 trial %0d tick %0d firing",ID,tick);
                if (ID==20 && tick==47 && (dut.test_mode_n !== 1 || dut.z !== 18'h20))
                    $fatal(1,"OUT 79 failed to inhibit A injection");
                if (ID==18 && tick==47 && (dut.z !== 18'h40 || dut.data.zp_n !== 3'b110))
                    $fatal(1,"Z parity inversion");
                if (ID==19 && tick==51 && (dut.store_data !== 16'h0080 || dut.store_p_n !== 2'b10))
                    $fatal(1,"storage parity inversion");
            end
            if (tick==(ID<2 ? 4 : 20) && ID<4) begin
                parity=dut.data_pins.cable_parity ^ (ID%2 ? 2'b10 : 2'b01);
                force dut.data_pins.cable_parity=parity;
            end
            if (tick==8 || tick==26) release dut.data_pins.cable_parity;
            // A second SAR fault after OP 0 must not change first-fault status.
            if (tick==18 && ID==0) begin
                inverted=dut.sp ^ 3'b001;
                force dut.sp=inverted;
            end
            if (tick==15 && (ID==14 || ID==15)) begin
                if (dut.z[7:0] !== sense[7:0]) $fatal(1,"OUT 79 data");
                out79_n=0;
                #1 out79_n=1;
            end
            if (tick==18 && (ID==14 || ID==15)) begin
                inverted=dut.sp ^ 3'b001;
                force dut.sp=inverted;
            end
            if (tick==18 && ID>=4 && ID<=6) begin
                inverted=dut.sp ^ (3'b100>>(ID-4));
                force dut.sp=inverted;
            end
            if (tick==19) release dut.sp;
            if (tick==15 && ID>=7 && ID<=9) begin
                inverted=dut.data.bp_n ^ (3'b100>>(ID-7));
                force dut.data.bp_n=inverted;
            end
            if (tick==16) release dut.data.bp_n;
            if (tick==15 && ID==10) begin
                prediction=~dut.data.arithmetic.prediction_n[3];
                force dut.data.arithmetic.sheet_dg976.w65=prediction;
            end
            if (tick==15 && ID==11) begin
                prediction=~dut.data.arithmetic.prediction_n[1];
                force dut.data.arithmetic.sheet_dk976.w68=prediction;
            end
            if (tick==15 && ID==12) begin
                inverted=dut.data.ap ^ 3'b100;
                force dut.data.ap=inverted;
            end
            if (tick==16) begin
                release dut.data.arithmetic.sheet_dg976.w65;
                release dut.data.arithmetic.sheet_dk976.w68;
                release dut.data.ap;
            end
            if (tick==7 && ID==13) begin
                inverted=dut.data.ap ^ 3'b100;
                force dut.data.ap=inverted;
                #1;
                if (dut.check_error[2] !== 1) $fatal(1,"inhibit test did not inject ALU error");
            end
            if (tick==8) release dut.data.ap;
            if (tick==19 && ID==0 && dut.checks.sampled_ok[2] !== 0)
                $fatal(1,"lockout test did not inject second fault");
            if (tick==0 && {dut.checks.stop_mode,dut.checks.bypass,dut.test_mode_n} !== 3'b100)
                $fatal(1,"CU005 initial modes");
            if (tick==19 && (ID==14 || ID==15) &&
                {dut.checks.stop_mode,dut.checks.bypass} !== (ID==14 ? 2'b11 : 2'b00))
                $fatal(1,"CU005 OUT 79 mode");
            if (check !== (tick>=sample) ||
                hard_stop !== (tick>=sample && ID!=14 && ID!=15) ||
                check_ipl !== (tick>=sample && ID==15) ||
                dut.checks.sheet_ck006.captured !== (tick>=sample ? expected : 17'b0))
                $fatal(1,"hard_stop %b check %b check_ipl %b fault %0d tick %0d CK006 %h expected %h at %0d",
                       hard_stop,check,check_ipl,ID,tick,dut.checks.sheet_ck006.captured,expected,sample);
        end
        if (ID==0 || ID==6) begin
            @(osc); #3;
            if (cycle !== 0 || hard_stop !== 1) $fatal(1,"instruction grant after stop");
        end
        if (ID==6) begin
            check_reset=1;
            #1 check_reset=0;
            #1;
            if (check !== 0 || hard_stop !== 1) $fatal(1,"check reset");
            start_cd_n=0;
            repeat (8) @(osc);
            #3 start_cd_n=1;
            if (hard_stop !== 0) $fatal(1,"restart");
            repeat (8) @(osc);
            #3;
            if (cycle !== 3'b100 || check !== 0 || hard_stop !== 0) $fatal(1,"I1 restart");
        end
        reset=1;
        repeat (2) @(osc);
        #3;
        if ({check,hard_stop,check_ipl} !== 0 || dut.checks.sheet_ck006.captured !== 0)
            $fatal(1,"fault %0d reset did not clear CK006",ID);
        done=1;
    end
endmodule

module parity_tb;
    wire [20:0] done;
    for (genvar n=0; n<21; n=n+1) begin : trials
        parity_trial #(.ID(n)) trial (.done(done[n]));
    end
    initial begin
        if ($test$plusargs("wave")) begin
            $dumpfile("build/ald/parity.vcd");
            $dumpvars(0,parity_tb.trials[0].trial.dut.checks,
                      parity_tb.trials[2].trial.dut.checks,
                      parity_tb.trials[10].trial.dut.checks,
                      parity_tb.trials[15].trial.dut.checks,
                      parity_tb.trials[18].trial.dut.diagnostic,
                      parity_tb.trials[18].trial.dut.checks);
        end
        wait (&done);
        $display("PASS 21 parity trials including hard stop, restart, bypass, IPL request and OUT 78/79");
        $finish;
    end
    initial #10000 $fatal(1,"parity test timeout");
endmodule
