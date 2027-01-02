`timescale 1ns/1ps
module smi_ipl_tb;
 reg clk=0, soe_n=1,swe_n=1;
 reg [5:0] sa=0;
 reg [15:0] w;
 wire [15:0] sd,sram_data;
 wire [17:0] sram_addr;
 wire sram_ce_n,sram_oe_n,sram_we_n,sram_ub_n,sram_lb_n;
 reg [15:0] mem[0:65535];
 always #10 clk=!clk;
 smi_ipl dut(.*);
 assign sd=swe_n ? 16'bz : w;
 assign sram_data=sram_ce_n || sram_oe_n ? 16'bz : mem[sram_addr];
 always @(posedge sram_we_n) if(!sram_ce_n) begin
   if(!sram_lb_n) mem[sram_addr][7:0]<=sram_data[7:0];
   if(!sram_ub_n) mem[sram_addr][15:8]<=sram_data[15:8];
 end
 task wr(input [5:0] a,input [15:0] v);
 begin sa=a; w=v; #200; swe_n=0; #400; swe_n=1; #360; end
 endtask
 reg [15:0] r;
 task rd(input [5:0] a);
 begin sa=a; #200; soe_n=0; #395; r=sd; #5; soe_n=1; #360; end
 endtask
 task ready(input integer bitno);
 begin rd(1); while(r[bitno]!==1) rd(1); end
 endtask
 integer i;
 reg [111:0] msg=112'ha803000e11c8800c51445774a803;
 initial begin
   #1000; rd(0); if(r!==16'h3705) $fatal;
   wr(0,0); ready(7); wr(1,14); wr(2,5);
   for(i=13;i>=0;i=i-1) begin ready(8); wr(3,msg[i*8+:8]); end
   ready(9); rd(2); if(r!==12) $fatal;
   wr(4,0);
   for(i=0;i<7;i=i+1) if(mem[512+i]!==msg[111-i*16-:16]) $fatal;
   $display("PASS SMI Write IPL 14 bytes at 0400 status 0C"); $finish;
 end
 initial #20000000 $fatal(1,"Timeout status %h PC %h",dut.status,dut.pc);
endmodule
