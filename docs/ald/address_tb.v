`timescale 1ns/1ps
module address_tb;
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
 localparam I1=3'b100, I2=3'b010, I3=3'b001;
 integer calls=0;
 reg trace;
 // Check at call entry and D.T3. R0 holds the instruction return address
 // through I2 and I3 while TAR and SAR follow operand addresses.
 task automatic access(input [2:0] expected_cycle, input [17:0] address, input [15:0] word,
                       input [17:0] pc, next_address, input final_cycle);
  integer tick;
  begin
   for (tick=0; tick<16; tick=tick+1) begin
    @(osc_8mhz); #3;
    if (frame_call !== (tick<4) || cycle !== expected_cycle || frame_store_new !== 0)
     $fatal(1,"call %0d tick %0d frame %b cycle %b",calls,tick,frame_call,cycle);
    if (tick==0) sense=word;
    if (frame_call && (sar !== address || {frame_address,sar[0]} !== address))
     $fatal(1,"call %0d tick %0d SAR %h frame %h expected %h",calls,tick,sar,frame_address,address);
    if ({machine_check,hard_stop,check_ipl} !== 0)
     $fatal(1,"machine check call %0d tick %0d CK006 %b",calls,tick,dut.checks.sheet_ck006.captured);
    if (frame_call && dut.sp !== {~^address[17:16],~^address[15:8],~^address[7:0]})
     $fatal(1,"call %0d SAR parity %b",calls,dut.sp);
    if (tick==0 && (tar !== address || read_ls(0) !== (expected_cycle==I1 ? address : pc)))
     $fatal(1,"call %0d R0 %h TAR %h",calls,read_ls(0),tar);
    if (trace && tick==0)
     $display("call %0d cycle %b SAR %h TAR %h R0 %h", calls,cycle,sar,tar,read_ls(0));
   end
   if ((expected_cycle==I1 && op !== word) || last_cycle !== final_cycle ||
       read_ls(0) !== pc || sar !== next_address || tar !== next_address)
    $fatal(1,"call %0d OP %h R0 %h TAR %h SAR %h expected %h %h",calls,op,read_ls(0),tar,sar,pc,next_address);
   calls=calls+1;
  end
 endtask
 integer n;
 initial begin
  trace=$test$plusargs("trace");
  if ($test$plusargs("wave")) begin
   $dumpfile("build/ald/address.vcd");
   $dumpvars(0,address_tb);
  end
  #1 reset=1; test_reset=1;
  #25 test_reset=0;
  repeat (32) @(osc_8mhz);
  #1 reset=0;
  repeat (2) @(osc_8mhz);
  #1 force dut.data.z_n=~18'h0fffc;
  force dut.data.set_tar=1;
  #1 release dut.data.set_tar;
  #1 release dut.data.z_n;
  for (n=0; n<8; n=n+1) seed(n,18'h0fffc);
  seed(5,18'h00fe);
  seed(3,18'h3fffe);
  seed(4,18'h1fffc);
  seed(6,18'h2fffc);
  access(I1,'h0fffc,'h8112,'h0fffe,'h0fffe,1);
  access(I1,'h0fffe,'h9112,'h10000,'h10000,1);
  access(I1,'h10000,'ha809,'h0fffa,'h0fffa,1);
  access(I1,'h0fffa,'ha80c,'h10008,'h10008,1);
  access(I1,'h10008,'h2109,'h1000a,'h10004,0);
  access(I2,'h10004,'h1234,'h1000a,'h1000a,1);
  if (read_ls(1) !== 'h1234) $fatal(1,"halfword return");
  access(I1,'h1000a,'h4106,'h1000c,'h20000,0);
  access(I2,'h20000,'h0003,'h1000c,'h20002,0);
  access(I3,'h20002,'h5678,'h1000c,'h1000c,1);
  if (read_ls(1) !== 'h35678) $fatal(1,"fullword return");
  access(I1,'h1000c,'h6905,'h1000e,'h30001,0);
  access(I2,'h30001,'h0102,'h1000e,'h1000e,1);
  if (read_ls(1) !== 'h35602) $fatal(1,"odd character return");
  access(I1,'h1000e,'h8112,'h10010,'h10010,1);
  access(I1,'h10010,'h3088,'h3fffe,'h3fffe,1);
  access(I1,'h3fffe,'h8112,'h00000,'h00000,1);
  access(I1,'h00000,'h8112,'h00002,'h00002,1);
  access(I1,'h00002,'h5088,'h000fe,'h000fe,1);
  access(I1,'h000fe,'h8112,'h00100,'h00100,1);
  access(I1,'h00100,'h8112,'h00102,'h00102,1);
  $display("PASS %0d frame calls, 18-bit PC, branch and operand carries, SAR parity, TAR and R0",calls);
  $finish;
 end
 initial #30000 $fatal(1,"address test timeout");
endmodule
