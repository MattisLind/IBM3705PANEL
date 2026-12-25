module ipl #(parameter integer STORAGE_KIB=128)(
 input scanner_run, timer_tick, bypass_ccu_check, output hard_stop,
 input clk, load, csb1_present,
 input line20_dcd, line20_dsr, output reg line20_dtr,
 input line20_rx, line20_rx_tick, line20_cts, line20_bit_tick, output line20_rts, line20_tx, line20_tx_valid,
 input line23_dcd, line23_dsr, line23_cts, line23_bit_tick, b_rx, b_tick,
 output b_rts, b_valid, b_tx, output reg line23_dtr,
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
 reg scanner_check, service;
 wire [15:0] sdlc_crc,bsc_crc;
 wire waiting;
 ccu cpu(.waiting(waiting),.sdlc_crc(sdlc_crc),.bsc_crc(bsc_crc),.irq1(scanner_check),.irq2(service && csb1_present),.timer_tick(timer_tick),.bypass_ccu_check(bypass_ccu_check),.hard_stop(hard_stop),.clk(clk),.load(load),.preload(1'b0),
   .irq3(irq),.req(cpu_req),.addr(cpu_addr),.be(cpu_be),.wd(cpu_wd),.ack(ack && !steal),.rd(rd),
   .io_req(io_req),.io_write(io_write),.port_no(port_no),.io_out(io_out),
   .io_in(io_in),.io_ack(io_req),.retire(retire),.pc(pc),.ir(ir),
   .inspect(inspect),.gr(gr),.level(level),.fault(fault),
   .io_check(io_check),.l5_flags(l5_flags),.pending(pending),.grp(),.carry(carry),.zero(zero),.copying(),.machine_cycle(cycle),.cycle_end());
 // Type 2 CSB1 diagnostic check and ICW store (GC30-3004-6 ch. 7, B-9/10).
 wire [17:0] adapter_in;
 reg [15:0] bar;
 function selected;
   input [15:0] address;
   begin
     selected=address>=16'h0840 && address<=16'h08be && !address[0];
   end
 endfunction
 wire csb1=csb1_present && selected(bar);
 // Low six interface bits are unique throughout this block.
 reg [33:0] words[0:63];
 reg [33:0] snapshot;
 reg [5:0] scan, owner;
 reg clearing, in_l2;
 wire [33:0] current=words[bar[6:1]];
 wire [33:0] candidate=words[scan];
 wire write_icw=io_req && io_write && csb1 && port_no>=7'h44 && port_no<=7'h46;
 // Synchronous modem leads for ABAR 0840 and 0846.
 // scanner_run enables new completions. A pending request survives a pause.
 // R5 Type 2 PCF 2 requests service on carrier, advancing to 4
 // only with DSR. Interfaces 020 and 023 have independent leads.
 wire line20=scan==6'h20;
 wire line23=scan==6'h23;
 wire monitor_dsr=candidate[13:10]==2;
 wire carrier=(line20 && line20_dcd) || (line23 && line23_dcd);
 wire dsr=line20 ? line20_dsr : line23_dsr;
 // Type 2 monitor (PCF 4/5) returns to PCF 2 on low DSR.
 // Preserve DTR and the latched carrier indication during service.
 wire lost_dsr=(line20 || line23) && candidate[13:11]==3'b010 && !dsr;
 // GC30-3004-6 ch. 7. Transfer PDF to the line serializer and
 // request the next character only when the previous one has drained.
 wire tx_mode=line20 && candidate[17:14]==9;
 wire tx_idle;
 wire tx_start=tx_mode && candidate[13:10]==8;
 wire b_mode=line23 && candidate[17:14]==12;
 wire b_idle;
 wire b_start=b_mode && candidate[13:10]==8;
 wire b_take=b_mode && (b_start || candidate[13:10]==9) && b_rts && line23_cts && b_idle;
 wire b_end=b_mode && candidate[13:10]==12 && b_idle && b_rts;
 wire tx_take=b_take || tx_mode && (tx_start || candidate[13:10]==9) &&
              line20_rts && line20_cts && tx_idle;
 wire tx_end=b_end || tx_mode && candidate[13:10]==12 && tx_idle && line20_rts;
 wire rx_flag,rx_abort,rx_pending,rx_error;
 wire [7:0] rx_data;
 wire rx_mode=line20 && dsr && carrier &&
              (candidate[17:10]==8'h85 || candidate[17:10]==8'h84 ||
               candidate[17:10]==8'h96 || candidate[17:10]==8'h97);
 wire receive=rx_mode && rx_pending;
 wire repeat_flag=receive && rx_flag && candidate[13:10]==6;
 wire [7:0] b_data;
 wire b_pending;
 wire b_receive=b_pending && b_mode && (candidate[13:10]==5 || candidate[13:10]==7);
 wire complete=scanner_run && csb1_present && !service && (level!=2 || waiting) && !candidate[32] &&
               (candidate[13:10]==1 || candidate[13:10]==15 ||
                (monitor_dsr && carrier) || lost_dsr || tx_take || tx_end || receive || b_receive);
 wire [3:0] next_pcf=tx_take ? 9 : tx_end ? 5 : monitor_dsr ? (dsr ? 4'h4 : 4'h2) : lost_dsr ? 4'h2 : 4'h0;
 wire grant=complete && !clearing && !write_icw;
 bsc_rx b_receiver(.clk(clk),.rx(b_rx),.tick(b_tick && scanner_run),
   .reset(load || !line23_dtr || !line23_dcd || !line23_dsr || b_rts ||
          (write_icw && bar[6:1]==6'h23 && port_no==7'h45)),
   .ack(grant && b_receive),.pending(b_pending),.data(b_data));
 sdlc_rx receiver(.clk(clk),.reset(load || !line20_dtr || line20_rts),
   .tick(line20_rx_tick && scanner_run && line20_dsr && line20_dcd),.rx(line20_rx),
   .ack(grant && receive),.pending(rx_pending),.flag(rx_flag),.aborted(rx_abort),
   .error(rx_error),.data(rx_data));
 sdlc_tx b_sender(.clk(clk),.reset(load || !line23_dtr),
   .start(b_start && !clearing && !write_icw && scanner_run && csb1_present),
   .take(grant && b_take),.done(grant && b_end),.pdf(candidate[25:18]),
   .raw(1'b1),.tick(line23_bit_tick && line23_cts && scanner_run),
   .idle(b_idle),.rts(b_rts),.tx(b_tx),.valid(b_valid));
 sdlc_tx transmitter(.clk(clk),.reset(load || !line20_dtr),
   .start(tx_start && !clearing && !write_icw && scanner_run && csb1_present),
   .take(grant && tx_take && line20),.done(grant && tx_end && line20),.pdf(candidate[25:18]),
   .raw(candidate[26]),.tick(line20_bit_tick && line20_cts && scanner_run),
   .idle(tx_idle),.rts(line20_rts),.tx(line20_tx),.valid(line20_tx_valid));
 always @(posedge clk)
   if(load) begin
     line20_dtr<=0;
     line23_dtr<=0;
   end
   else if(!clearing && !write_icw && complete && !monitor_dsr && !lost_dsr && !tx_take && !tx_end && !receive && !b_receive) begin
     if(line20) line20_dtr<=candidate[13:10]==1;
     if(line23) line23_dtr<=candidate[13:10]==1;
   end
 reg [33:0] updated;
 always @* begin
   updated=current;
   case(port_no)
     7'h44: begin
       updated[33]=current[33] && !io_out[15];
       updated[31]=current[31] && !io_out[13];
       updated[28]=current[28] && !io_out[10];
       updated[32]=current[32] && !io_out[14];
       updated[27:18]=io_out[9:0];
     end
     7'h45: updated[17:10]=io_out[7:0];
     default: updated[9:0]=io_out[9:0];
   endcase
 end
 always @(posedge clk) begin
   if(load) begin
     in_l2<=0; scan<=0; clearing<=1; service<=0; owner<=0;
   end else begin
     in_l2<=level==2 && !waiting;
     if(service && level==2 && io_req && !io_write && port_no==7'h40) service<=0;
     if(clearing || !write_icw) scan<=scan+1'b1;
     if(clearing && &scan) clearing<=0;
     if(grant && !repeat_flag) begin
       owner<=scan; service<=1;
     end
   end
 end
 // Clear distributed RAM during the synchronous ROS copy.
 always @(posedge clk)
   if(clearing) words[scan]<=0;
   else if(write_icw) words[bar[6:1]]<=updated;
   else if(complete && b_receive)
     words[scan]<={candidate[33],1'b1,candidate[31:26],b_data,8'hc7,candidate[9:0]|10'd4};
   else if(complete && receive)
     words[scan]<={candidate[33] || rx_abort,!(rx_flag || rx_abort),candidate[31] || rx_error,
                   candidate[30:29],candidate[28] || rx_flag,candidate[27:26],
                   (rx_flag || rx_abort) ? candidate[25:18] : rx_data,
                   4'h9,(rx_flag || rx_abort) ? 4'h6 : 4'h7,10'b0};
   else if(complete) words[scan]<={candidate[33],1'b1,candidate[31:30],
                                    monitor_dsr || ((lost_dsr || tx_take || tx_end) && candidate[29]),
                                    tx_take ? candidate[26] : candidate[28],candidate[27:14],next_pcf,candidate[9:0]};
 wire [15:0] interrupt_bar={8'h08,~owner[5],owner,1'b0};
 wire [33:0] visible=level==1 ? current : snapshot;

 always @(posedge clk) begin
   if(load) begin
     bar<=0; scanner_check<=0; snapshot<=0;
     test_mode<=1;
     program_check<=0;
   end else if(service && level==2 && !waiting && !in_l2) begin
     bar<=interrupt_bar;
     snapshot<=words[owner];
   end else if(io_req && io_write) begin
     case(port_no)
       7'h40: begin
         bar<=io_out[15:0];
         if(level==3 || level==4) snapshot<=words[io_out[6:1]];
       end
       7'h79: begin
         if(io_out[5]) test_mode<=1;
         if(io_out[4]) test_mode<=0;
       end
       7'h43: if(csb1) begin
         if(io_out[2] && (io_out[15] ^ io_out[14])) scanner_check<=io_out[15];
       end else if(test_mode && io_out[15:0]==16'h4206) program_check<=1;

       7'h77: if(io_out[2]) program_check<=0;
       default: ;
     endcase
   end
 end
 // Type 2 ABAR readback, fixed bit 4 and nine interface bits (B-6).
 assign io_in=port_no==7'h7c ? {2'b0,sdlc_crc} :
              port_no==7'h7b ? {2'b0,bsc_crc} :
              port_no==7'h77 ? adapter_in | {3'b0,service && csb1_present,14'b0} :
              port_no==7'h40 ? {8'b00000010,bar[9:1],1'b0} :
              port_no==7'h43 ? {2'b0,{12{csb1 && scanner_check}},4'b0} :
              port_no==7'h76 ? {3'b0,scanner_check,14'b0} :
              port_no==7'h44 ? {2'b0,csb1 ? visible[33:18] : 16'b0} :
              port_no==7'h45 ? {2'b0,csb1 ? visible[17:2] : 16'b0} :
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

// Synchronous bit enable. The receiver samples tx when valid is asserted.
// SCF bit 7 inhibits stuffing for flag and abort characters.
module sdlc_tx(input clk, reset, start, take, done, raw, tick,
               input [7:0] pdf, output idle, output reg rts, output tx, valid);
 reg [7:0] shift;
 reg [3:0] remaining;
 reg [2:0] ones;
 reg bypass;
 wire stuff=ones==5;
 assign idle=remaining==0 && !stuff;
 assign valid=tick && !idle;
 assign tx=idle || (!stuff && shift[0]);
 always @(posedge clk)
   if(reset || done) begin
     rts<=0; remaining<=0; ones<=0; bypass<=0; shift<=0;
   end else begin
     if(start) rts<=1;
     if(take) begin
       shift<=pdf; remaining<=8; bypass<=raw;
       if(raw) ones<=0;
     end else if(valid) begin
       if(stuff) ones<=0;
       else begin
         ones<=(!bypass && shift[0]) ? ones+1'b1 : 0;
         shift<={1'b0,shift[7:1]};
         remaining<=remaining-1'b1;
       end
     end
   end
endmodule

// NRZ receive clock enable. Recognize flags before committing the eighth
// bit and discard each stuffed zero. Hold one event until its scan slot.
module sdlc_rx(input clk, reset, tick, rx, ack,
               output reg pending, flag, aborted, error, output reg [7:0] data);
 reg synced;
 reg [2:0] ones, count;
 reg [7:0] shift;
 reg [6:0] history;
 wire delimiter={rx,history}==8'h7e;
 always @(posedge clk)
   if(reset) begin
     pending<=0; flag<=0; aborted<=0; error<=0; synced<=0;
     ones<=0; count<=0; shift<=0; history<=7'h7f; data<=0;
   end else begin
     if(ack) pending<=0;
     if(tick) begin
       history<={rx,history[6:1]};
       ones<=!rx ? 0 : ones==7 ? 7 : ones+1'b1;
       if(delimiter || (synced && ones==6 && rx)) begin
         synced<=delimiter; count<=0;
         pending<=1; flag<=delimiter; aborted<=!delimiter;
         error<=(pending && !ack) || (delimiter && synced && count!=7);
       end else if(synced && (rx || ones!=5)) begin
         shift<={rx,shift[7:1]};
         count<=count+1'b1;
         if(count==7) begin
           data<={rx,shift[7:1]};
           pending<=1; flag<=0; aborted<=0; error<=pending && !ack;
         end
       end
     end
   end
endmodule

// Hunt for EBCDIC SYN at any bit phase. NCP consumes SYN and checks
// the block via the CCU CRC register. Never overwrite an unread PDF.
module bsc_rx(input clk, reset, tick, rx, ack,
              output reg pending, output reg [7:0] data);
 reg [7:0] shift;
 reg [2:0] count;
 reg synced;
 wire [7:0] assembled={rx,shift[7:1]};
 always @(posedge clk)
   if(reset) begin
     count<=0; pending<=0; synced<=0; shift<=0; data<=0;
   end else begin
     if(ack) pending<=0;
     if(tick) begin
       shift<=assembled;
       if(synced) count<=count+1'b1;
       if(synced ? &count : assembled==8'h32) begin
         if(pending && !ack) synced<=0;
         else begin
           synced<=1; pending<=1; data<=assembled;
         end
       end
     end
   end
endmodule
