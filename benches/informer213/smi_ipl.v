// Pi direct-mode SMI. Use 10/20/10/8 at 50 MHz or slower.
// Sample bundled SA/SD during the synchronized write strobe.
module smi_ipl(input clk, input [5:0] sa, input soe_n,swe_n,
 inout [15:0] sd, output [17:0] sram_addr, inout [15:0] sram_data,
 output sram_ce_n,sram_oe_n,sram_we_n,sram_lb_n,sram_ub_n);
 reg [1:0] div=0;
 always @(posedge clk) div<=div+1'b1;
`ifdef XILINX
 wire cpu_clk;
 BUFG core_clock(.I(div[1]),.O(cpu_clk));
`else
 wire cpu_clk=div[1];
`endif
 reg [2:0] sw=7;
 wire push=sw[2:1]==2'b10;
 reg load=1;
 reg [15:0] count=0;
 wire cr,dr,rv,tag,dout,stop,fault,error;
 wire [7:0] response;
 wire [17:0] pc;
 wire [2:0] level;
 reg [20:0] ticks=0;
 wire tick=ticks==1249999;
 always @(posedge cpu_clk) begin
   sw<={sw[1:0],swe_n};
   if(push && sa==0) load<=sd[0];
   if(push && sa==1) count<=sd;
   ticks<=load || tick ? 0 : ticks+1'b1;
 end
 // SA2/3/4 write pulses submit command, submit byte, consume response.
 wire [15:0] status={load,stop,fault,error,tag,dout,rv,dr,cr,7'b0};
 wire [15:0] value=sa==0 ? 16'h3705 : sa==1 ? status :
                   sa==2 ? {8'b0,response} : sa==3 ? pc[15:0] :
                   sa==4 ? {11'b0,level,pc[17:16]} : 16'b0;
 assign sd=!soe_n && swe_n ? value : 16'bz;

 wire req;
 wire [17:0] addr;
 wire [15:0] wd;
 wire [1:0] be;
 reg [1:0] phase=0;
 wire ack=phase==3;
 always @(posedge cpu_clk)
   phase<=load || !req ? 0 : phase+1'b1;
 assign sram_addr={1'b0,addr[17:1]};
 assign sram_ce_n=phase==0;
 assign sram_oe_n=phase==0 || |be;
 reg writing=0;
 always @(posedge cpu_clk) writing<=phase==1 && |be && !load;
 assign sram_we_n=!writing;
 assign sram_lb_n=be==2;
 assign sram_ub_n=be==1;
 assign sram_data=phase!=0 && |be ? wd : 16'bz;

 ipl #(.STORAGE_KIB(128)) core(
 .clk(cpu_clk),.load(load),.scanner_run(1'b1),.csb1_present(1'b1),
 .timer_tick(tick),.bypass_ccu_check(1'b0),.hard_stop(stop),
 .line20_dcd(1'b0),.line20_dsr(1'b0),.line20_cts(1'b0),
 .line20_rx(1'b1),.line20_rx_tick(1'b0),.line20_bit_tick(1'b0),
 .line23_dcd(1'b0),.line23_dsr(1'b0),.line23_cts(1'b0),
 .line23_bit_tick(1'b0),.b_rx(1'b1),.b_tick(1'b0),
 .cmd_valid(push && sa==2),.cmd(sd[7:0]),.count(count),.cmd_ready(cr),
 .data_valid(push && sa==3),.data(sd[7:0]),.data_ready(dr),
 .response_valid(rv),.response_tag(tag),.response_data(dout),
 .response(response),.response_ready(push && sa==4),
 .req(req),.addr(addr),.be(be),.wd(wd),.ack(ack),.rd(sram_data),
 .inspect(3'b0),.pc(pc),.level(level),.fault(fault),.error(error));
endmodule
