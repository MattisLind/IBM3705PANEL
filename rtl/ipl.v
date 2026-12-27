module ipl #(parameter integer STORAGE_KIB=128)(
 input scanner_run, timer_tick, bypass_ccu_check, output hard_stop,
 input clk, load, csb1_present,
 input line20_dcd, line20_dsr, output line20_dtr,
 input line20_rx, line20_rx_tick, line20_cts, line20_bit_tick, output line20_rts, line20_tx, line20_tx_valid,
 input line23_dcd, line23_dsr, line23_cts, line23_bit_tick, b_rx, b_tick,
 output b_rts, b_valid, b_tx, output line23_dtr, line23_new_sync, output [4:0] line23_clock_mode,
 input cmd_valid, input [7:0] cmd, input [15:0] count, output cmd_ready,
 input data_valid, input [7:0] data, output data_ready,
 output response_data, response_tag, output response_valid, output [7:0] response, input response_ready,
 output req, output [17:0] addr, output [1:0] be, output [15:0] wd,
 input ack, input [15:0] rd,
 input [2:0] inspect, output [17:0] gr,
 output retire, output [17:0] pc, output [15:0] ir, output [2:0] level,
 output carry, zero, fetching, fault, error, irq, output [17:0] pointer, output [9:0] residual,
 output [17:0] incwar, io_in, output [15:0] control, flags, command_reg, data_buffer,
 output steal, output io_req, io_write, output [6:0] port_no, output [17:0] io_out
);
 wire cpu_req,dma,io_check;
 // GC30-3004-6 ch. 5. Preserve the interrupted address in L1.
 reg [17:0] lagging;
 always @(posedge clk)
   if(load) lagging<=0;
   else if(retire && level!=1 && !io_check) lagging<=pc;
 wire [15:0] pending;
 wire [1:0] l5_flags;
 wire [2:0] cycle;
 assign fetching=cpu_req && cycle==3 && !steal;
 wire [17:0] ca_addr,cpu_addr;
 wire [1:0] ca_be,cpu_be;
 wire [15:0] ca_wd,cpu_wd;
 // Use free slots between CPU accesses. Never preempt a stalled transfer.
 reg held;
 assign steal=held || (dma && !cpu_req && !hard_stop);
 always @(posedge clk) held<=!load && steal && !ack;
 assign req=steal || cpu_req;
 assign addr=steal ? ca_addr : cpu_addr;
 // SY27-0107-6 vol. 1 7-240. The armed store writes the diagnostic
 // mask instead of memory. Model the corrected single-bit data path
 // and one outstanding double-bit injection for the Initial Test.
 reg test_mode, program_check;
 reg arm_mask, damaged, storage_check;
 reg [15:0] injection;
 reg [17:0] damaged_addr;
 wire capture=arm_mask && |cpu_be;
 wire multiple=|(injection & (injection-16'd1));
 assign be=steal ? ca_be : capture ? 2'b00 : cpu_be;
 assign wd=steal ? ca_wd : (multiple ? cpu_wd ^ injection : cpu_wd);
 always @(posedge clk) begin
   if(load) begin
     arm_mask<=0; injection<=0; damaged<=0; damaged_addr<=0; storage_check<=0;
   end else begin
     if(io_req && io_write && port_no==7'h79) begin
       if(io_out[4]) begin arm_mask<=0; injection<=0; end
       else if(io_out[12] && (test_mode || io_out[5])) arm_mask<=1;
     end
     if(io_req && io_write && port_no==7'h77 && io_out[14]) storage_check<=0;
     if(req && ack) begin
       if(!steal && capture) begin
         injection<=cpu_wd; arm_mask<=0;
       end else if(|be) begin
         if(!steal && multiple) begin damaged<=1; damaged_addr<=addr; end
         else if(addr==damaged_addr) damaged<=0;
       end else if(damaged && addr==damaged_addr) storage_check<=1;
     end
   end
 end
 wire scanner_check, service;
 wire [15:0] sdlc_crc,bsc_crc;
 wire waiting;
 ccu cpu(.waiting(waiting),.sdlc_crc(sdlc_crc),.bsc_crc(bsc_crc),.irq1(scanner_check),.irq2(service && csb1_present),.timer_tick(timer_tick),.bypass_ccu_check(bypass_ccu_check),.hard_stop(hard_stop),.clk(clk),.load(load),.preload(1'b0),
   .irq3(irq),.req(cpu_req),.addr(cpu_addr),.be(cpu_be),.wd(cpu_wd),.ack(ack && !steal),.rd(rd),
   .io_req(io_req),.io_write(io_write),.port_no(port_no),.io_out(io_out),
   .io_in(io_in),.io_ack(io_req),.retire(retire),.pc(pc),.ir(ir),
   .inspect(inspect),.gr(gr),.level(level),.fault(fault),
   .io_check(io_check),.l5_flags(l5_flags),.pending(pending),.grp(),.carry(carry),.zero(zero),.copying(),.machine_cycle(cycle),.cycle_end());
 wire csb1, entering_l2;
 wire [17:0] scanner_in, adapter_in;
 scanner csb(
   .clk(clk),.load(load),.scanner_run(scanner_run),.csb1_present(csb1_present),
   .waiting(waiting),.level(level),.io_req(io_req),.io_write(io_write),.port_no(port_no),.io_out(io_out),
   .scanner_check(scanner_check),.service(service),.csb1(csb1),.entering_l2(entering_l2),
   .readback(scanner_in),
   .line20_dcd(line20_dcd),.line20_dsr(line20_dsr),.line20_dtr(line20_dtr),
   .line20_rx(line20_rx),.line20_rx_tick(line20_rx_tick),.line20_cts(line20_cts),
   .line20_bit_tick(line20_bit_tick),.line20_rts(line20_rts),.line20_tx(line20_tx),
   .line20_tx_valid(line20_tx_valid),
   .line23_dcd(line23_dcd),.line23_dsr(line23_dsr),.line23_cts(line23_cts),
   .line23_bit_tick(line23_bit_tick),.line23_dtr(line23_dtr),
   .line23_clock_mode(line23_clock_mode),.line23_new_sync(line23_new_sync),
   .b_rx(b_rx),.b_tick(b_tick),.b_rts(b_rts),.b_valid(b_valid),.b_tx(b_tx));
 always @(posedge clk) begin
   if(load) begin
     test_mode<=1;
     program_check<=0;
   end else if(!entering_l2 && io_req && io_write) begin
     case(port_no)
       7'h79: begin
         if(io_out[5]) test_mode<=1;
         if(io_out[4]) test_mode<=0;
       end
       7'h43: if(!csb1 && test_mode && io_out[15:0]==16'h4206) program_check<=1;
       7'h77: if(io_out[2]) program_check<=0;
       default: ;
     endcase
   end
 end
 assign io_in=port_no==7'h7c ? {2'b0,sdlc_crc} :
              port_no==7'h7b ? {2'b0,bsc_crc} :
              port_no==7'h77 ? adapter_in | {3'b0,service && csb1_present,14'b0} :
              (port_no==7'h40 || port_no==7'h43 || port_no==7'h44 ||
               port_no==7'h45 || port_no==7'h76) ? scanner_in :
              port_no==7'h7e ? adapter_in | {12'b0,io_check,5'b0} :
              port_no==7'h74 ? lagging : port_no==7'h79 ? {8'b0,l5_flags,adapter_in[7:0]} :
              port_no==7'h7f ? {2'b0,pending} : port_no==7'h7d ? {3'b0,storage_check,storage_check,program_check,1'b0,storage_check,10'b0} : adapter_in;
 wire ready,valid,accept;
 assign cmd_ready=ready && !hard_stop;
 assign response_valid=valid && !hard_stop;
 assign data_ready=accept && !hard_stop;
 ca2 #(.STORAGE_KIB(STORAGE_KIB)) adapter(.clk(clk),.load(load),.cmd_valid(cmd_valid && !hard_stop),.cmd(cmd),.count(count),
   .cmd_ready(ready),.data_valid(data_valid && !hard_stop),.data(data),.data_ready(accept),
   .response_data(response_data),.response_tag(response_tag),.response_valid(valid),.response(response),.response_ready(response_ready && !hard_stop),
   .out(io_req && io_write),.port_no(port_no),.value(io_out),.in_data(adapter_in),
   .dma(dma),.addr(ca_addr),.be(ca_be),.wd(ca_wd),.ack(ack && steal),.rd(rd),
   .flags(flags),.command_reg(command_reg),.data_buffer(data_buffer),
   .incwar(incwar),.control(control),.error(error),.irq(irq),.pointer(pointer),.residual(residual));
endmodule
