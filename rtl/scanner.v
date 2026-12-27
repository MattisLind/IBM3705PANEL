module scanner(
 input clk, load, scanner_run, csb1_present,
 input waiting, input [2:0] level,
 input io_req, io_write, input [6:0] port_no, input [17:0] io_out,
 output reg scanner_check, service,
 output csb1, entering_l2, output reg [17:0] readback,
 input line20_dcd, line20_dsr, output line20_dtr,
 input line20_rx, line20_rx_tick, line20_cts, line20_bit_tick, output line20_rts, line20_tx, line20_tx_valid,
 input line23_dcd, line23_dsr, line23_cts, line23_bit_tick, b_rx, b_tick,
 output b_rts, b_valid, b_tx, output line23_dtr, line23_new_sync, output [4:0] line23_clock_mode
);
 // Type 2 CSB1 diagnostic check and ICW store (GC30-3004-6 ch. 7, B-9/10).
 reg [15:0] bar;
 function selected;
   input [15:0] address;
   begin
     selected=address>=16'h0840 && address<=16'h08be && !address[0];
   end
 endfunction
 assign csb1=csb1_present && selected(bar);
 // Low six interface bits are unique throughout this block.
 // One RAM write port. Bit service takes precedence over a simultaneous
 // program store (PoO p.81, MLM II B-200). Buffer the instruction, not
 // a stale read/modify/write result. CCU outputs are separated by cycles.
 localparam [5:0] SDLC=6'h20, BSC=6'h23;
 reg [34:0] words[0:63]; // [34] = ICW 41, waiting for the shared IPR
 reg [33:0] snapshot;
 reg [5:0] cursor, owner;
 reg clearing, in_l2, released;
 reg deferred;
 reg [6:0] saved_port;
 reg [15:0] saved_out;
 wire running=scanner_run && csb1_present && !clearing && !load;
 wire bit_visit=running && (b_tick || line23_bit_tick);
 wire [5:0] scan=bit_visit ? BSC : cursor;
 wire line20=scan==SDLC;
 wire line23=scan==BSC;
 wire [34:0] current=words[bar[6:1]];
 wire [34:0] candidate=words[scan];
 wire store=io_req && io_write && csb1 && port_no>=7'h44 && port_no<=7'h46;
 wire write_icw=(store || deferred) && !bit_visit;
 wire [6:0] dest=deferred ? saved_port : port_no;
 wire [15:0] value=deferred ? saved_out : io_out[15:0];
 wire visit=running && !write_icw;
 wire [3:0] lcd=candidate[17:14], pcf=candidate[13:10];
 wire [7:0] pdf=candidate[25:18];
 wire [9:0] sdf=candidate[9:0];
 wire carrier=(line20 && line20_dcd) || (line23 && line23_dcd);
 wire dsr=(line20 && line20_dsr) || (line23 && line23_dsr);
 wire cts=line20 ? line20_cts : line23_cts;
 wire mode=pcf==1, disable_line=pcf==15;
 wire set_dtr=visit && (mode || disable_line);
 // Set Mode latches exported to the line clock source (PoO pp.88-89).
 reg [4:0] clock_mode;
 reg dtr23, new_sync;
 assign line23_clock_mode=clock_mode;
 assign line23_new_sync=new_sync;
 always @(posedge clk) begin
   if(load) begin clock_mode<=0; new_sync<=0; end
   else if(visit && line23) begin
     if(mode || disable_line) clock_mode<=mode ? sdf[4:0] : 0;
     new_sync<=lcd[3:1]==3'b110 && pcf==10;
   end
 end
 assign line23_dtr=dtr23;
 always @(posedge clk)
   if(load) dtr23<=0;
   else if(set_dtr && line23) dtr23<=mode && sdf[5];

 wire tx_idle,rx_flag,rx_abort,rx_pending,rx_error;
 wire [7:0] rx_data;
 wire tx_mode=line20 && lcd==9;
 wire tx_start=tx_mode && pcf==8;
 wire tx_take=tx_mode && (pcf==8 || pcf==9) && line20_rts && cts && tx_idle;
 wire tx_end=tx_mode && pcf==12 && tx_idle && line20_rts;
 wire receive=line20 && dsr && carrier && rx_pending &&
              ((lcd==8 && (pcf==4 || pcf==5)) || (lcd==9 && (pcf==6 || pcf==7)));
 wire delimiter=receive && (rx_flag || rx_abort);
 wire repeat_flag=receive && rx_flag && pcf==6;
 sdlc_line line_020(
   .clk(clk),.load(load),.run(scanner_run),
   .dcd(line20_dcd),.dsr(line20_dsr),.cts(line20_cts),
   .dtr_write(set_dtr && line20),.dtr_value(mode && sdf[5]),.dtr(line20_dtr),
   .rx(line20_rx),.rx_tick(line20_rx_tick),.rx_ack(visit && receive),
   .rx_pending(rx_pending),.rx_flag(rx_flag),.rx_abort(rx_abort),.rx_error(rx_error),.rx_data(rx_data),
   .start(tx_start && visit),.take(visit && tx_take),
   .done(visit && tx_end),.pdf(pdf),.sdf(sdf),.raw(candidate[26]),
   .tx_tick(line20_bit_tick),.idle(tx_idle),.rts(line20_rts),.tx(line20_tx),.valid(line20_tx_valid));

 wire b_mode=line23 && lcd[3:1]==3'b110;
 wire [3:0] b_pcf;
 wire [9:0] b_sdf;
 wire [7:0] b_data;
 wire b_receive,b_transfer,b_turn;
 wire restart=write_icw && bar[6:1]==BSC &&
              (dest==7'h46 || (dest==7'h45 && current[17:10]!=value[7:0]));
 bsc_line line_023(
   .clk(clk),.load(load),.visit(visit && line23),.restart(restart),
   .ascii(lcd[0]),.pcf(pcf),.sdf(sdf),.pdf(pdf),.dtr(dtr23),.cts(line23_cts),
   .rx(b_rx),.rx_tick(b_tick && b_mode),.tx_tick(line23_bit_tick && b_mode),
   .rts(b_rts),.valid(b_valid),.tx(b_tx),.next_pcf(b_pcf),.next_sdf(b_sdf),
   .assembled(b_data),.receive(b_receive),.transfer(b_transfer),.turnaround(b_turn));

 // GC30-3004-6 pp.81,86-88 and MLM II B-310. An error suppresses
 // the interlock, not the next character or its interrupt.
 wire checked_tx=pcf==9 || pcf==10 || pcf==13;
 wire modem=(line20 || line23) && ((!dsr && (pcf==5 || pcf==7 || pcf==8 || checked_tx)) ||
                                   (!cts && checked_tx));
 wire character=tx_take || (receive && !delimiter) || (b_mode && (b_receive || b_transfer));
 wire control=mode || (disable_line && !dsr && !carrier) || (dsr && (pcf==2 || pcf==3));
 wire request=control || character || tx_end || (delimiter && !repeat_flag) || (b_mode && b_turn);
 wire grant=visit && !service && (candidate[34] || request);
 reg [34:0] updated, result;
 always @* begin
   updated=current;
   case(dest)
     7'h44: begin
       updated[33:30]=current[33:30] & ~value[15:12];
       updated[28]=current[28] && !value[10];
       updated[27:18]=value[9:0];
     end
     7'h45: updated[17:10]=value[7:0];
     default: updated[9:0]=value[9:0];
   endcase
 end
 always @* begin
   result=candidate;
   result[34]=(candidate[34] || request) && service;
   // No-op and unused prepare-to-turn (start-stop only), fig. 7-4.
   if(pcf!=0 && pcf!=11) result[29]=carrier;
   if(b_mode) begin
     result[13:10]=b_pcf;
     result[9:0]=b_sdf;
     if(b_receive) result[25:18]=b_data;
   end
   if(control) result[13:10]=pcf==2 ? 4 : 0;
   if(tx_start && line20_rts && cts) result[13:10]=9;
   if(tx_take || tx_end) begin
     result[13:10]=tx_take ? 9 : 5;
     if(tx_take) result[28]=candidate[26];
   end
   if(receive) begin
     result[33]=candidate[33] || rx_abort;
     result[28]=candidate[28] || rx_flag;
     if(!delimiter) result[25:18]=rx_data;
     result[17:10]=delimiter ? 8'h96 : 8'h97;
     result[9:0]=0;
   end
   if(modem) result[30]=1;
   if((character && candidate[32]) || (receive && rx_error)) result[31]=1;
   if(request) result[32]=!delimiter;
   if(result[33] || result[31] || result[30]) result[32]=0;
 end
 always @(posedge clk) begin
   if(load) begin
     cursor<=0; clearing<=1; service<=0; owner<=0; deferred<=0;
     in_l2<=0; released<=0;
   end else begin
     if(store && bit_visit) begin
       deferred<=1; saved_port<=port_no; saved_out<=io_out[15:0];
     end else if(write_icw) deferred<=0;
     if(clearing || (!bit_visit && !write_icw)) cursor<=cursor+1'b1;
     if(clearing && &cursor) clearing<=0;
     if(level!=1) in_l2<=level==2 && !waiting;
     if(entering_l2) released<=0;
     if(service && level==2 && !released && io_req && !io_write && port_no==7'h40) begin
       service<=0; released<=1;
     end
     if(grant) begin owner<=scan; service<=1; end
   end
 end
 always @(posedge clk)
   if(clearing) words[cursor]<=0;
   else if(write_icw) words[bar[6:1]]<=updated;
   else if(visit) words[scan]<=result;
 wire [15:0] interrupt_bar={8'h08,~owner[5],owner,1'b0};
 wire [33:0] visible=level==1 ? current[33:0] : snapshot;

 assign entering_l2=service && level==2 && !waiting && !in_l2;
 always @(posedge clk) begin
   if(load) begin
     bar<=0; scanner_check<=0; snapshot<=0;
   end else if(entering_l2) begin
     bar<=interrupt_bar;
     snapshot<=words[owner][33:0];
   end else if(io_req && io_write) begin
     case(port_no)
       7'h40: begin
         bar<=io_out[15:0];
         if(level==3 || level==4) snapshot<=words[io_out[6:1]][33:0];
       end
       7'h43: if(csb1 && io_out[2] && (io_out[15] ^ io_out[14]))
         scanner_check<=io_out[15];
       default: ;
     endcase
   end
 end
 // Type 2 ABAR readback, fixed bit 4 and nine interface bits (B-6).
 always @* begin
   case(port_no)
     7'h40: readback={8'b00000010,bar[9:1],1'b0};
     7'h43: readback={2'b0,{12{csb1 && scanner_check}},4'b0};
     7'h44: readback={2'b0,csb1 ? visible[33:18] : 16'b0};
     7'h45: readback={2'b0,csb1 ? visible[17:2] : 16'b0};
     7'h76: readback={3'b0,scanner_check,14'b0};
     default: readback=18'b0;
   endcase
 end
endmodule
