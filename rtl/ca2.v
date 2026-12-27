// Type 2 adapter 1, interface A. Inbound control words with ordinary Write chaining.
// Command and response streams use valid/ready on the rising edge.
module ca2 #(parameter integer STORAGE_KIB=128)(
 input clk, load,
 input cmd_valid, input [7:0] cmd, input [15:0] count, output cmd_ready,
 input data_valid, input [7:0] data, output data_ready,
 output response_data, response_tag, output response_valid, output [7:0] response, input response_ready,
 input out, input [6:0] port_no, input [17:0] value, output reg [17:0] in_data,
 output dma, output [17:0] addr, output [1:0] be, output [15:0] wd,
 input ack, input [15:0] rd, output reg error,
 output reg [17:0] incwar, output reg [15:0] control,
 output [15:0] flags, command_reg, data_buffer,
 output reg irq, output reg [17:0] pointer, output reg [9:0] residual
);
 localparam IDLE=0,SENSE=1,STATUS=2,SELECT=3,CW1=4,CW2=5,DATA=6,
            WRITE=7,STOP=8,REPLY=9,FAILED=10,
            OUT_WAIT=11,OUT_HI=12,OUT_LO=13,OUT_FETCH=14,OUT_SEND=15;
 reg [3:0] state;

 // control[13:12] are the INCWAR and OUTCWAR validity latches.
 reg [17:0] outcwar;
 reg [15:0] left;
 reg [7:0] special;
 reg reading, out_stop, attention;
 reg zero_override, inbound, chained, ordinary, write_break, channel_stop;
 wire [15:0] command_code=ordinary ? 16'h4000 : write_break ? 16'h0200 : 16'h0001;
 wire active=(state>=SELECT && state<=REPLY) || reading;

 reg [7:0] buffer, status;
 reg ipl_request, enabled, selected, reset_seen, pci, uninitialized;
 // GC30-3004-6 App B. Wrap only between channel transactions.
 reg wrap;
 reg [8:0] diag_bus;
 reg [5:0] diag_tags;
 reg reject, noop;
 localparam NEUTRAL=0, ADDRESSED=1, PRESENT=2, ACCEPTED=3;
 reg [1:0] selection;
 wire ca_reset=selected && state==IDLE && out && port_no==7'h58 && value[0];
 wire mode=out && port_no==7'h57;
 wire release_irq=mode && value[4] && irq;
 // The lab ROS releases IPL without OUT 55. Arm at release, after
 // selection service, so earlier reads see only software-set bits.
 wire arm_ipl=state==SELECT && !ordinary && !write_break && release_irq;
 wire inbound_valid=control[13] || arm_ipl;
 wire entering=mode && value[3] && value[0];
 wire disconnect=mode && !entering;
 assign cmd_ready=!ca_reset && !wrap && !entering && enabled && state==IDLE && !irq && !control[9];
 assign data_ready=state==DATA;
 assign response_data=state==OUT_SEND;
 assign response_tag=attention && state==REPLY;
 assign response_valid=response_data || state==SENSE || state==STATUS || state==REPLY;
 // R5 send_carnstat adds channel end to device end.
 assign response=response_data ? buffer : response_tag ? 8'h80 :
                 state==SENSE ? {6'b0,uninitialized,1'b0} :
                 state==STATUS ? 8'h0c : status | {4'b0,status[2],3'b0};
 assign dma=state==OUT_HI || state==OUT_LO || state==OUT_FETCH || state==CW1 || state==CW2 || state==WRITE;
 assign addr=(state==WRITE || state==OUT_FETCH) ? {pointer[17:1],1'b0} :
             reading ? outcwar : incwar;
 assign be=state==WRITE ? (pointer[0]?2'b01:2'b10) : 2'b00;
 assign wd={buffer,buffer};
 assign flags={wrap,zero_override,control[13:12],pci,1'b0,attention,active && !attention,1'b0,write_break,channel_stop,reset_seen,3'b0,selected};
 assign command_reg=noop ? 16'h1000 : reading ? 16'h2080 : attention ? 16'b0 : |special ? 16'h0008 : active ? (command_code |
                             (state>=STOP || (ordinary && inbound) ? 16'h20 : 0)) : 0;
 assign data_buffer=reading ? 16'h0200 : |special ? {special,8'b0} : ordinary ? 16'h0100 : write_break ? 16'h0900 : 0;
 always @* begin
   in_data=0;
   case(port_no)
     7'h50: in_data=incwar;
     7'h51: in_data=outcwar;
     7'h52: in_data={8'b0,residual};
     7'h53: in_data={2'b0,reject,5'b0,uninitialized,7'b0,pointer[17:16]};
     7'h54: in_data={2'b0,status,8'b0};
     7'h55: in_data={2'b0,flags};
     7'h58: in_data={2'b0,diag_bus,5'b00010,pointer[17:16]};
     7'h5b: in_data={2'b0,diag_tags,4'b0,selection!=NEUTRAL,selection==PRESENT,4'b0};
     7'h59: in_data=pointer;
     7'h5a: in_data={2'b0,data_buffer};
     7'h5c: in_data={2'b0,command_reg};
     7'h70: in_data={STORAGE_KIB[13:0],4'b0}; // GC30-3004-6 App. B
     7'h77: in_data=irq ? 18'h8 : 0;
     7'h79: in_data=9;
     7'h7e: in_data={16'b0,ipl_request,1'b0};
     default: in_data=0;
   endcase
 end
 always @(posedge clk) begin
   if(load) begin
     reject<=0; noop<=0; selection<=NEUTRAL;
     wrap<=0; diag_bus<=0; diag_tags<=0;
     state<=IDLE; ipl_request<=1; irq<=0; error<=0; enabled<=0; selected<=0;
     pci<=0; reset_seen<=1; uninitialized<=1; status<=0;
     zero_override<=0; reading<=0; attention<=0; out_stop<=0; special<=0; control<=0; inbound<=0; chained<=0; ordinary<=0; write_break<=0; channel_stop<=0;
     incwar<=0; outcwar<=0; pointer<=0; residual<=0; left<=0;
   end else begin
     if(out && port_no==7'h77 && value[15]) begin
       ipl_request<=0; uninitialized<=0;
     end
     if(out && port_no==7'h50) incwar<=value;
     if(out && port_no==7'h51) outcwar<=value;
     if(out && port_no==7'h54) status<=value[15:8];
     if(out && port_no==7'h55) control<=value[15:0] | (control & 16'h3000);
     if(out && port_no==7'h56) control<=control & ~(value[15:0] & 16'h3000);
     // Offline initial selection for device 0660. Observe settled tags
     // at OUT boundaries. Command decode is limited to No-Op.
     if(ca_reset || (wrap && disconnect)) begin
       diag_bus<=0; diag_tags<=0; selection<=NEUTRAL;
       reject<=0; noop<=0; status<=0;
     end else if(wrap && out) begin
       case(port_no)
         7'h53: if(value[15]) begin reject<=1; status[1]<=1; end
         7'h58: diag_bus<=value[15:7];
         7'h5b: begin
           diag_tags<=value[15:10];
           if(!value[11]) begin selection<=NEUTRAL; noop<=0; end
           else case(selection)
             NEUTRAL: if(value[15:12]==4'b1100 && diag_bus==9'h0c1) selection<=ADDRESSED;
             ADDRESSED: if(value[15:12]==4'b1000) selection<=PRESENT;
             PRESENT: if(value[15:12]==4'b1010) begin
               selection<=ACCEPTED; noop<=diag_bus==9'h007;
             end
             default: ;
           endcase
         end
         default: ;
       endcase
     end
     if(mode) begin
       if(state==IDLE) begin
         wrap<=entering;
       end
       selected<=value[3];
       if(value[7]) begin pci<=1; irq<=1; end
       if(value[4]) begin pci<=0; irq<=0; end
       if(value[1]) channel_stop<=0;
       if(value[2]) reset_seen<=0;
       if(value[8]) enabled<=1;
     end
     case(state)
       IDLE: if(!ca_reset && !wrap && !entering && control[9] && !irq) begin
         // B-33: present Attention after L3 release, without a new request.
         attention<=1; state<=REPLY;
       end else if(cmd_valid && cmd_ready) case(cmd)
         // Initial selection only. No CCW data phase or control-word fetch.
         8'h31,8'h32,8'h51,8'h52: begin special<=cmd; irq<=1; state<=STOP; end
         8'h02: begin reading<=1; left<=count; state<=OUT_WAIT; end
         8'h03: state<=STATUS;
         8'h04: state<=SENSE;
         8'h05: begin state<=SELECT; irq<=1; left<=count; end
         8'h01: begin ordinary<=1; left<=count; state<=SELECT; end
         8'h09: begin write_break<=1; left<=count; state<=SELECT; end
         default: begin state<=FAILED; error<=1; end
       endcase
       SENSE: if(response_ready) state<=STATUS;
       STATUS,REPLY: if(response_ready) begin
         state<=IDLE; selected<=0; status<=0;
         if(attention) begin attention<=0; control[9]<=0; end
         if(state==REPLY) begin zero_override<=0; reading<=0; special<=0; inbound<=0; ordinary<=0; write_break<=0; uninitialized<=0; end
       end
       // IPL has a selection interrupt and implicit validity. 09 and 01 wait
       // for software validity alone. Only the terminal CW consumes it.
       SELECT: begin
         if(arm_ipl) control[13]<=1;
         if(inbound_valid && (ordinary || write_break || release_irq)) state<=CW1;
       end
       CW1: if(ack) begin
         // Terminal fetch wins over simultaneous software set.
         if(!rd[12]) control[13]<=0;
         zero_override<=rd[13]; chained<=rd[12]; residual<=rd[11:2]; pointer[17:16]<=rd[1:0];
         incwar<=incwar+2;
         // A short ordinary Write can end within a chained CW.
         // Only fetch its successor if host data remains.
         // A short terminal Write can stop before zero override fires.
         // Count exhaustion with override needs a separate IRQ/rearm sequence.
         if(rd[15:14]!=2'b10 || (rd[13] && (rd[12] || !write_break || left>={6'b0,rd[11:2]})) || rd[11:2]==0 || left==0 ||
            (rd[12] ? !(ordinary || write_break) || (ordinary && left=={6'b0,rd[11:2]}) :
                      left>{6'b0,rd[11:2]})) begin
           error<=1; state<=FAILED;
         end else state<=CW2;
       end
       CW2: if(ack) begin
         inbound<=1; pointer[15:0]<=rd; incwar<=incwar+2; state<=DATA;
       end
       DATA: if(data_valid) begin buffer<=data; state<=WRITE; end
       WRITE: if(ack) begin
         pointer<=pointer+1'b1; residual<=residual-1'b1; left<=left-1'b1;
         if(left==1) begin zero_override<=0; channel_stop<=residual!=1; state<=STOP; irq<=1; end
         else if(residual==1 && chained) state<=CW1;
         else state<=DATA;
       end
       // Type 2 output chain. An OUT STOP with chaining completes
       // the current Read locally and retains validity for the next one.
       OUT_WAIT: if(control[12]) state<=OUT_HI;
       OUT_HI: if(ack) begin
         if(rd[15] || rd[13] || rd[11:2]==0 || left<{6'b0,rd[11:2]}) begin
           error<=1; state<=FAILED;
         end else begin
           out_stop<=rd[14]; chained<=rd[12];
           if(!rd[12]) control[12]<=0;
           residual<=rd[11:2]; pointer[17:16]<=rd[1:0];
           outcwar<=outcwar+2; state<=OUT_LO;
         end
       end
       OUT_LO: if(ack) begin
         pointer[15:0]<=rd; outcwar<=outcwar+2; state<=OUT_FETCH;
       end
       OUT_FETCH: if(ack) begin
         buffer<=pointer[0] ? rd[7:0] : rd[15:8]; state<=OUT_SEND;
       end
       OUT_SEND: if(response_ready) begin
         pointer<=pointer+1'b1; residual<=residual-1'b1; left<=left-1'b1;
         if(residual!=1) state<=OUT_FETCH;
         else if(!chained) begin irq<=1; state<=STOP; end
         else if(out_stop) begin status<=8'h04; state<=REPLY; end
         else state<=OUT_HI;
       end
       STOP: if(release_irq) state<=REPLY;
       default: ;
     endcase
   end
 end
endmodule
