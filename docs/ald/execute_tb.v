`timescale 1ns/1ps
module execute_tb;
 reg osc_8mhz=0, reset=0, test_reset=0, program_stop_n=1;
 reg [15:0] sense=16'h8112;
 wire [15:0] op;
 wire [17:0] a,b,z,tar,sar,sdr;
 wire [4:0] ls_address;
 wire write_ls_n,set_op,set_sar,set_tar;
 wire [2:0] set_sdr, check_error;
 wire [3:0] abcd, phase;
 wire [2:0] cycle;
 wire storage_call_n;
 wire [17:1] frame_address;
 wire frame_call, frame_mem_reset, frame_store_new;
 wire [15:0] write_data;
 wire [1:0] write_parity;
 wire machine_check, last_cycle,branch_met,zero_cond,carry_cond;
 wire hard_stop, check_ipl;
 wire out79_n=1, check_reset=0, start_cd_n=1;
 ald_execute dut(.io_data(18'b0), .io_port(), .io_read(), .io_write(),
        .power_reset(1'b0), .load_button(1'b0), .sample_a(1'b0), .sample_b(1'b0),
        .panel_reset(), .bootstrap(), .loaded(), .ipl1(), .ipl2(),
        .read_parity({~^sense[15:8], ~^sense[7:0]}), .out78_n(1'b1), .*);
 always #62.5 osc_8mhz=~osc_8mhz;
 always @(osc_8mhz) begin
  #3;
  if (!reset && frame_call && dut.sp !== {~^sar[17:16],~^sar[15:8],~^sar[7:0]})
   $fatal(1,"OP %h SAR %h parity %b",op,sar,dut.sp);
  if (!reset && {machine_check,hard_stop,check_ipl} !== 0)
   $fatal(1,"OP %h unexpected machine check CK006 %b",op,dut.checks.sheet_ck006.captured);
 end
 task seed(input [4:0] index,input [17:0] value);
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
 function automatic [17:0] read_ls(input [4:0] index);
  reg [20:0] raw;
  begin
   raw = ~{dut.data.registers.sheet_df002.store[31-index],
    dut.data.registers.sheet_dg002.store[31-index],
    dut.data.registers.sheet_dh002.store[31-index],
    dut.data.registers.sheet_dj002.store[31-index],
    dut.data.registers.sheet_dk002.store[31-index],
    dut.data.registers.sheet_dl002.store[31-index],
    dut.data.registers.sheet_dm002.store[31-index]};
   read_ls = {raw[19:18],raw[16:9],raw[7:0]};
  end
 endfunction
 // Sample D.T3 after the falling-edge local store writes have settled.
 task automatic step(input [15:0] word, expected_op,
                     input [2:0] expected_cycle, input final_cycle,
                     input [17:0] pc, r1, address, input taken);
  integer i;
  begin
   sense = word;
   for (i=0;i<16;i=i+1) begin
    @(osc_8mhz); #3;
    if (storage_call_n !== (i>=4) || frame_call !== (i<4) || frame_store_new !== 0)
     $fatal(1,"unexpected call OP %h tick %0d",op,i);
    if (dut.cs005_w401 !== (expected_cycle==3'b100 && i>=4 && i<8))
     $fatal(1,"CS005 I1.B timing OP %h tick %0d",op,i);
    if (expected_cycle!=3'b100 && (op !== expected_op || set_op !== 0))
     $fatal(1,"OP during operand access %h tick %0d",op,i);
    if (cycle !== expected_cycle)
     $fatal(1,"sense %h cycle %b expected %b",word,cycle,expected_cycle);
   end
   if ({abcd,phase} !== 8'h11 || op !== expected_op ||
       last_cycle !== final_cycle || branch_met !== taken)
    $fatal(1,"OP %h timing %h%h last %b branch %b",op,abcd,phase,last_cycle,branch_met);
   if (read_ls(0) !== pc || read_ls(1) !== r1 || sar !== address || tar !== address)
    $fatal(1,"OP %h R0 %h R1 %h SAR %h TAR %h",op,read_ls(0),read_ls(1),sar,tar);
   for (i=2; i<8; i=i+1)
    if (read_ls(i) !== 18'h100+i) $fatal(1,"OP %h corrupted R%0d",op,i);
  end
 endtask

 task automatic single(input [15:0] word, input [17:0] pc, r1, input taken);
  step(word,word,3'b100,1,pc,r1,pc,taken);
 endtask
 // The second sequence uses an immutable response table. The frame address
 // alone selects data at each read call. Observe stores without changing it.
 function automatic [15:0] response(input [17:1] address);
  case ({address,1'b0})
   18'h11e: response=16'h2181; // store halfword
   18'h120: response=16'h4182; // store fullword
   18'h122: response=16'h2880; // register high to even
   18'h124: response=16'h2881; // register high to odd
   18'h126: response=16'h2980; // register low to even
   18'h128: response=16'h2981; // register low to odd
   18'h12a: response=16'h2900; // even to register low
   18'h12c: response=16'h2801; // odd to register high
   18'h12e: response=16'h2800; // even to register high
   18'h130: response=16'h2901; // odd to register low
   18'h132: response=16'h2101; // load halfword
   18'h134: response=16'h4102; // load fullword
   18'h102: response=16'h5aa5;
   18'h104: response=16'h9bd2;
   18'h106: response=16'h6b39;
   default: response=16'hxxxx;
  endcase
 endfunction

 integer writes=0, reads=0, trace_file=0;
 task automatic transaction(input [2:0] expected_cycle, input [17:0] address,
                            input [15:0] instruction, input store, input [15:0] data);
  integer tick;
  begin
   for (tick=0; tick<16; tick=tick+1) begin
    @(osc_8mhz); #3;
    if (cycle !== expected_cycle || frame_call !== (tick<4 || (store && tick>=8 && tick<12)) ||
        storage_call_n !== ~frame_call || frame_mem_reset !== (tick==12 || tick==13) ||
        frame_store_new !== (store && tick>=6 && tick<12))
     $fatal(1,"OP %h tick %0d cycle %b call %b store %b reset %b",
            instruction,tick,cycle,frame_call,frame_store_new,frame_mem_reset);
    if (frame_call && {frame_address,sar[0]} !== address)
     $fatal(1,"OP %h tick %0d address %h expected %h",instruction,tick,{frame_address,sar[0]},address);
    if (frame_call && !frame_store_new && phase==4'b1000) begin
     sense=response(frame_address);
     reads=reads+1;
    end
    if (trace_file)
     $fdisplay(trace_file,"%0.1f,%h,%b,%h,%h,%h,%h,%b,%b,%b,%h,%h,%h,%b",
               $realtime,instruction,cycle,abcd,phase,frame_address,sar,frame_call,
               frame_store_new,frame_mem_reset,sense,sdr,write_data,write_parity);
    if ((expected_cycle!=3'b100 || tick>=7) && op !== instruction)
     $fatal(1,"OP changed to %h during %h tick %0d",op,instruction,tick);
    if (frame_call && frame_store_new) begin
     if (write_data !== data || write_parity !== {~^data[15:8],~^data[7:0]})
      $fatal(1,"OP %h tick %0d write %h parity %b expected %h",
             instruction,tick,write_data,write_parity,data);
     if (phase==4'b1000) writes=writes+1;
    end
   end
  end
 endtask

 task automatic transfer(input [17:0] pc, input [15:0] instruction,
                         input [17:0] address, input store, input [15:0] data,
                         input [17:0] result);
  integer i;
  begin
   transaction(3'b100,pc,instruction,0,0);
   transaction(3'b010,address,instruction,store,data);
   if (instruction==16'h4182)
    transaction(3'b001,18'h104,instruction,1,16'h9bd1);
   if (instruction==16'h4102)
    transaction(3'b001,18'h106,instruction,0,0);
   for (i=2; i<8; i=i+1)
    if (read_ls(i) !== 18'h100+i) $fatal(1,"OP %h corrupted R%0d",instruction,i);
   if (read_ls(0) !== pc+2 || read_ls(1) !== result || last_cycle !== 1 ||
       sar !== pc+2 || tar !== pc+2)
    $fatal(1,"OP %h PC %h R1 %h expected %h",instruction,read_ls(0),read_ls(1),result);
  end
 endtask
 integer n;
 initial begin
  if ($test$plusargs("wave")) begin
   trace_file=$fopen("build/ald/store.csv","w");
   if (!trace_file) $fatal(1,"cannot write store.csv");
   $fdisplay(trace_file,"ns,instruction,cycle,ABCD,T0123,word_address,SAR,call,store_new,mem_reset,sense,SDR,write_data,write_parity");
   $dumpfile("build/ald/execute.vcd");
   $dumpvars(0,execute_tb);
  end
  #1 reset=1; test_reset=1;
  #25 test_reset=0;
  // Release before D.T2 so CM001 clears memory reset for the first A.
  repeat (32) @(osc_8mhz);
  #1 reset=0;
  repeat (2) @(osc_8mhz);
  // Seed the initial instruction address once, before the first A.T0.
  #1 force dut.data.z_n=~18'h100;
  force dut.data.set_tar=1;
  #1 release dut.data.set_tar;
  #1 release dut.data.z_n;
  for (n=0; n<8; n=n+1) seed(n,18'h100+n);

  // Sense words are supplied in execution order, including branch targets.
  single(16'h8112,18'h102,18'h112,0);
  single(16'h8804,18'h104,18'h112,0);
  if (zero_cond !== 0 || write_ls_n !== 1) $fatal(1,"unexpected branch");
  single(16'h9112,18'h106,18'h124,0);
  single(16'h2190,18'h108,18'h226,0);
  single(16'h21a0,18'h10a,18'h124,0);
  single(16'h21c0,18'h10c,18'h026,0);
  single(16'ha804,18'h112,18'h026,1);
  single(16'ha805,18'h110,18'h026,1);
  single(16'h2188,18'h112,18'h102,0);
  single(16'h21b0,18'h114,18'h102,0);
  if (write_ls_n !== 1) $fatal(1,"compare wrote destination");
  single(16'h8804,18'h11a,18'h102,1);
  if ({zero_cond,carry_cond} !== 2'b10) $fatal(1,"equal compare flags");
  $display("PASS ALD immediate, register arithmetic, XOR, compare and branches");

  // Halfword via R2, then fullword via R4. OP must survive operand reads.
  step(16'h2101,16'h2101,3'b100,0,18'h11c,18'h102,18'h102,0);
  step(16'hbeef,16'h2101,3'b010,1,18'h11c,18'hbeef,18'h11c,0);
  step(16'h4102,16'h4102,3'b100,0,18'h11e,18'hbeef,18'h104,0);
  step(16'h2345,16'h4102,3'b010,0,18'h11e,18'hbeef,18'h106,0);
  step(16'habcd,16'h4102,3'b001,1,18'h11e,18'h1abcd,18'h11e,0);
  $display("PASS ALD I1/I2 and I1/I2/I3 loads, 13 instructions in 16 cycles");

  // Start with R1 = 1ABCD from the preceding fullword load.
  transfer('h11e,'h2181,'h102,1,'habcd,'h1abcd);
  transfer('h120,'h4182,'h106,1,'habcd,'h1abcd);
  transfer('h122,'h2880,'h102,1,'haba5,'h1abcd);
  transfer('h124,'h2881,'h103,1,'h5aab,'h1abcd);
  transfer('h126,'h2980,'h102,1,'hcda5,'h1abcd);
  transfer('h128,'h2981,'h103,1,'h5acd,'h1abcd);
  transfer('h12a,'h2900,'h102,0,0,'h1ab5a);
  transfer('h12c,'h2801,'h103,0,0,'h1a55a);
  transfer('h12e,'h2800,'h102,0,0,'h15a5a);
  transfer('h130,'h2901,'h103,0,0,'h15aa5);
  transfer('h132,'h2101,'h102,0,0,'h05aa5);
  transfer('h134,'h4102,'h104,0,0,'h26b39);
  if (reads!=26 || writes!=7) $fatal(1,"unexpected frame counts %0d %0d",reads,writes);
  $display("PASS frame calls, 26 reads and 7 writes, character/halfword/fullword data and store parity");
  if (trace_file) $fclose(trace_file);
  $finish;
 end
 initial #50000 $fatal(1,"timeout");
endmodule
