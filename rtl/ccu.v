// 3705-II IPL subset. All requests remain stable through the acknowledging edge.
module ccu #(parameter ROM_FILE="build/ros.hex")(
 input timer_tick, bypass_ccu_check, output hard_stop,
 input clk, load, preload, irq1, irq2, irq3,
 output req, output [17:0] addr, output [1:0] be, output [15:0] wd,
 input ack, input [15:0] rd,
 output io_req, io_write, output [6:0] port_no, output [17:0] io_out,
 input [17:0] io_in, input io_ack,
 output waiting, output [15:0] sdlc_crc, bsc_crc,
 output reg retire, output reg [17:0] pc, output reg [15:0] ir,
 output reg carry, zero, output fault, copying,
 input [2:0] inspect, output [17:0] gr,
 output [2:0] level, output [1:0] grp,
 output reg io_check, output [15:0] pending, output [1:0] l5_flags,
 output [2:0] machine_cycle, output reg cycle_end
);
 // MLM Vol 1, 6-050. Upper bits select the IBM machine cycle.
 // Lower bits split a cycle only where the synchronous interfaces require it.
 localparam [2:0] IDLE=0,CS1=1,CS2=2,I1=3,I2=4,I3=5;
 localparam [4:0] HALTED={IDLE,2'd2}, WAIT_IRQ={IDLE,2'd1}, BAD={IDLE,2'd0}, COPY={CS1,2'd0},
                  FETCH={I1,2'd0}, EXEC={I1,2'd1}, IO={I1,2'd2},
                  HALF={I2,2'd0}, WORD={I2,2'd1}, WRITE_HALF={I2,2'd2}, WRITE_WORD={I2,2'd3},
                  MERGE={I3,2'd0}, WRITE_X={I3,2'd1};
 reg [4:0] state;
 assign machine_cycle=state[4:2];
 reg [17:0] g[0:7];
 reg [8:0] offset;
 (* rom_style = "block" *) reg [15:0] rom[0:255];
 reg [15:0] ros_word;
 // Prime on LOAD. Advance only after both lanes have been acknowledged.
 // The synchronous output register holds its value throughout a stall.
 wire advance=copying && ack && offset[0];
 wire [7:0] next_word=load ? 8'd0 : offset[8:1]+8'd1;
 initial $readmemh(ROM_FILE,rom);
 always @(posedge clk)
   if(load || advance) ros_word<=rom[next_word];
 reg [17:0] ea;
 reg [15:0] merged;
 reg [1:0] extension;
 // GC30-3004-6 ch.2. L1 and L2 share group zero. A suspended
 // level remains entered until EXIT, even while a higher level runs.
 reg [2:0] active;
 reg [5:2] masked, entered;
 reg interval_irq;
 reg diagnostic, call3, call4, svc4, testing, bypass;
 always @(posedge clk) begin
   if(load || (io_req && io_ack && io_write && port_no==7'h77 && io_out[6]))
     interval_irq<=0;
   else if(timer_tick && !testing) interval_irq<=1;
 end
 reg [17:0] bank[0:31];
 reg [3:0] saved_c, saved_z;
 assign l5_flags=active==5 ? {carry,zero} : {saved_c[3],saved_z[3]};
 assign pending={diagnostic,6'b0,call4,5'b0,interval_irq,call3,svc4};
 assign waiting=state==WAIT_IRQ;
 assign level=copying ? 3'd0 : active;
 assign grp=active<3 ? 0 : active[1:0]-2'd2;
 wire [2:0] winner=(io_check || irq1) ? 3'd1 : (!masked[2] && (diagnostic || irq2 || entered[2])) ? 3'd2 :
                   (!masked[3] && (irq3 || interval_irq || call3 || entered[3])) ? 3'd3 :
                   (!masked[4] && (call4 || svc4 || entered[4])) ? 3'd4 :
                   !masked[5] ? 3'd5 : 3'd0;
 wire [1:0] destination=winner==1 ? 2'd0 : winner[1:0]-2'd2;
 // Never withdraw a stalled fetch. Arbitrate only at retirement.
 wire preempt=state==FETCH && retire && winner!=0 && winner<active;
 assign gr=g[inspect];
 assign hard_stop=state==HALTED;
 assign fault=state==BAD;
 assign copying=state==COPY;
 wire [2:0] r=ir[10:8], base=ir[14:12], odd={ir[10:9],1'b1};
 reg [17:0] shared_iar;
 wire [17:0] src=r!=0 ? g[r] : active==1 && pc==18'h10 && !ir[0] ? shared_iar : 18'd0;
 wire [17:0] logic_result=ir[5] ? g[r]&g[base] : g[r]|g[base];
 wire [17:0] xr=g[r]^g[base];
 wire [18:0] arithmetic=ir[5] ? {1'b0,g[r]}-{1'b0,g[base]} : {1'b0,g[r]}+{1'b0,g[base]};
 wire [7:0] imm=ir[7:0];
 wire [7:0] part=ir[8] ? g[odd][7:0] : g[odd][15:8];
 wire [15:0] addend=ir[8] ? {8'b0,imm} : {imm,8'b0};
 wire [2:0] other={ir[14:13],1'b1};
 wire [7:0] character=ir[12] ? g[other][7:0] : g[other][15:8];
 wire [15:0] operand=ir[15] ? addend : ir[8] ? {8'b0,character} : {character,8'b0};
 wire subtract=ir[15] ? ir[13] : ir[5];
 wire [17:0] result=subtract ? g[odd]-{2'b0,operand} : g[odd]+{2'b0,operand};
 wire [15:0] decremented=g[odd][15:0]-(ir[8]?16'd1:16'h100);
 wire [7:0] byte_result=ir[6:4]==6 ? part&character : ir[6:4]==7 ? character>>1 : ir[6:4]==4 ? part^character :
                         ir[6:4]==5 ? part|character : character;
 wire balr=!ir[15] && !ir[11] && imm==8'h40;
 wire counted=!ir[15] && !ir[11] && (imm==8'h10 || imm==8'h30);
 wire [7:0] lane=ea[0] ? rd[7:0] : rd[15:8];
 wire [16:0] sum={1'b0,g[odd][15:0]}+{1'b0,operand};
 wire [17:0] disp=ir[14] ? {11'b0,ir[6:1],1'b0} : {7'b0,ir[10:1],1'b0};
 wire [17:0] target=ir[0] ? g[0]-disp : g[0]+disp;
 wire [17:0] origin=base==0 ? (ir[0]?18'h700:18'h780) : g[base];
 wire [17:0] effective=(origin+{11'b0,ir[6:2],ir[1]&ir[0],1'b0}) & 18'h3fffe;
 // GC30-3004-6 5-6. Capture only completed LH and OUT operands.
 reg [15:0] old_crc;
 reg [7:0] crc_data;
 always @(posedge clk)
   if(load) begin old_crc<=0; crc_data<=0; end
   else if(level>=1 && level<=4) begin
     if(state==HALF && !balr && ack && !ir[15] && !counted && !ir[11] && !ir[7]) old_crc<=rd;
     if(state==IO && io_ack && io_write) crc_data<=io_out[7:0];
   end
 function [15:0] accumulate;
   input [15:0] seed, polynomial;
   input [7:0] data;
   integer k;
   reg [15:0] v;
   begin
     v=seed^{8'b0,data};
     for(k=0;k<8;k=k+1)
       v=(v>>1)^(v[0]?polynomial:16'b0);
     accumulate=v;
   end
 endfunction
 assign sdlc_crc=accumulate(old_crc,16'h8408,crc_data);
 assign bsc_crc=accumulate(old_crc,16'ha001,crc_data);
 assign io_req=state==IO;
 assign io_write=!ir[3];
 assign port_no={base,ir[7:4]};
 assign io_out=g[r];
 // FET storage reads at A and commits a complete word at C. The two
 // handshake transactions stay within one IBM machine cycle.
 wire store_commit=state==WRITE_HALF || state==WRITE_WORD || state==WRITE_X;
 assign req=copying || (state==FETCH && !preempt) || state==HALF || state==WORD || state==MERGE || store_commit;
 assign addr=copying ? {9'b0,offset[8:1],1'b0} : state==FETCH ? g[0] :
             ((state==WORD && ir[7]) || state==WRITE_WORD || (state==MERGE && !ir[7])) ?
             ea+18'd2 : {ea[17:1],1'b0};
 // LOAD remains byte-wide. Instruction stores always replace both lanes.
 assign be=copying ? (offset[0]?2'b01:2'b10) : store_commit ? 2'b11 : 2'b00;
 assign wd=copying ? ros_word : merged;

 task flags;
 input nonzero;
 begin carry<=nonzero; zero<=!nonzero; end
 endtask
 task finish_op;
 begin retire<=1; cycle_end<=1; state<=FETCH; end
 endtask
 integer i;
 always @(posedge clk) begin
   retire<=0; cycle_end<=0;
   if(load) begin
     state<=preload ? FETCH : COPY;
     offset<=0; io_check<=0; shared_iar<=0; active<=1; masked<=4'hf; entered<=0;
     testing<=1; bypass<=0; diagnostic<=0; call3<=0; call4<=0; svc4<=0;
     saved_c<=0; saved_z<=0;
     for(i=0;i<32;i=i+1) bank[i]<=0;
     carry<=0; zero<=0;
     g[0]<=18'h10;
     for(i=1;i<8;i=i+1) g[i]<=0;
   end else if(preempt || (state==WAIT_IRQ && winner!=0)) begin
     if(destination!=grp) begin
       saved_c[grp]<=carry; saved_z[grp]<=zero;
       carry<=saved_c[destination]; zero<=saved_z[destination];
       for(i=0;i<8;i=i+1) begin
         bank[{grp,i[2:0]}]<=g[i];
         g[i]<=bank[{destination,i[2:0]}];
       end
     end
     if(winner==1) begin
       shared_iar<=grp==0 ? g[0] : bank[0];
       g[0]<=18'h10;
     end else if(winner!=5 && !entered[winner])
       g[0]<={9'b0,destination,7'b0}+18'h80;
     if(winner!=1) entered[winner]<=1;
     active<=winner; state<=FETCH;
   end else case(state)
     HALTED: state<=HALTED;
     WAIT_IRQ: ;
     COPY: if(ack) begin
       cycle_end<=1;
       offset<=offset+1'b1;
       if(&offset) state<=FETCH;
     end
     FETCH: if(ack) begin
       pc<=g[0]; ir<=rd; g[0]<=g[0]+18'd2;
       state<=EXEC;
     end
     EXEC: begin
       casez(ir)
         16'b0???0???01000000: begin // BALR
           // MLM 6-240. Read the sequential word in I2 without consuming it.
           ea<=g[0]; cycle_end<=1; state<=HALF;
         end
         16'hb840: begin
           if(active!=1) entered[active]<=0;
           if(active==5) svc4<=1;
           retire<=1; cycle_end<=1; state<=WAIT_IRQ;
         end
         16'b10111???1???????: begin // BCT
           g[odd][15:0]<=decremented;
           if(ir[8] ? |decremented : |decremented[15:8])
             g[0]<=ir[0] ? g[0]-{11'b0,ir[6:1],1'b0} : g[0]+{11'b0,ir[6:1],1'b0};
           finish_op;
         end
         16'b10110???????????: begin carry<=part<imm; zero<=part==imm; finish_op; end
         16'b0???0???00?10000: begin // ICT, STCT
           ea<=g[base]; g[base]<=g[base]+1'b1; cycle_end<=1; state<=HALF;
         end
         16'b0???0???00001000,16'b0???0???01111000,
         16'b0???0???010?1000,16'b0???0???01101000: begin // LCR, LCOR, XCR, OCR, NCR
           if(!ir[6] || &ir[6:4]) g[odd][17:16]<=0;
           if(ir[8]) g[odd][7:0]<=byte_result; else g[odd][15:8]<=byte_result;
           carry<=!ir[6] ? ~^character : &ir[6:4] ? character[0] : |byte_result;
           zero<=!(|byte_result); finish_op;
         end
         16'b0???0???00111000: begin // CCR
           carry<=part<character; zero<=part==character; finish_op;
         end
         16'b0???0???1101?000,16'b0???0???1110?000: begin // OR/NR, OHR/NHR
           g[r][15:0]<=logic_result[15:0];
           if(ir[3]) g[r][17:16]<=logic_result[17:16];
           if(r!=0) flags(ir[3] ? |logic_result : |logic_result[15:0]);
           finish_op;
         end
         16'b0???0???1111?000: begin // LOR, LOHR
           g[r]<=ir[3] ? g[base]>>1 : {3'b0,g[base][15:1]};
           if(r!=0) begin
             carry<=g[base][0];
             zero<=ir[3] ? !(|g[base][17:1]) : !(|g[base][15:1]);
           end
           finish_op;
         end
         16'b0???0???10000000: begin
           g[r][15:0]<=g[base][15:0]; // LHR retains the destination X bits.
           if(r!=0) flags(|g[base][15:0]);
           finish_op;
         end
         16'b0???0???10010000,16'b0???0???101?0000: begin // AHR, SHR, CHR
           if(!(&ir[5:4])) begin
             g[r][15:0]<=arithmetic[15:0];
             if(ir[5]) g[r][17:16]<=0;
           end
           if(r!=0 || (&ir[5:4])) begin
             carry<=ir[5] ? g[r][15:0]<g[base][15:0] : arithmetic[15:0]<g[r][15:0];
             zero<=!(|arithmetic[15:0]);
           end
           finish_op;
         end
         16'b10101???????????,16'b10011???????????,16'b10001???????????: begin
           if(ir[13] || (ir[12]?carry:zero)) g[0]<=target;
           finish_op;
         end
         16'b11??1???????????: begin
           if(part[~{ir[13:12],ir[7]}]) g[0]<=target;
           finish_op;
         end
         16'b10000???????????: begin
           if(ir[8]) g[odd][7:0]<=imm; else g[odd][15:8]<=imm;
           flags(|imm); finish_op;
         end
         16'b10010???????????,16'b10100???????????,
         16'b0???0???00011000,16'b0???0???00101000: begin
           g[odd]<=result;
           carry<=subtract ? g[odd][15:0]<operand : sum[16];
           zero<=ir[8] ? !(|result[15:0]) : !(|result[15:8]);
           finish_op;
         end
         16'b10111???00?000??: begin // BAL, LA
           ea<=g[0]; cycle_end<=1; state<=HALF;
         end
         16'b0???0???10011000,16'b0???0???10101000,16'b0???0???10111000: begin
           if(!(&ir[5:4])) g[r]<=arithmetic[17:0];
           if(r!=0 || (&ir[5:4])) begin
             carry<=arithmetic[18]; zero<=!(|arithmetic[17:0]);
           end
           finish_op;
         end
         16'b0???0???10001000: begin // LR
           g[r]<=g[base];
           if(r!=0) flags(|g[base]);
           finish_op;
         end
         16'b0???0???11000000: begin
           g[r][15:0]<=xr[15:0];
           if(r!=0) flags(|xr[15:0]);
           finish_op;
         end
         16'b11000???????????: begin
           g[odd]<=g[odd]^{2'b0,addend};
           flags(|(part^imm)); finish_op;
         end
         16'b11010???????????: begin
           g[odd]<=g[odd]|{2'b0,addend};
           flags(|(part|imm)); finish_op;
         end
         16'b11100???????????: begin // NRI
           if(ir[8]) g[odd][7:0]<=part&imm; else g[odd][15:8]<=part&imm;
           flags(|(part&imm)); finish_op;
         end
         16'b11110???????????: begin flags(|(part&imm)); finish_op; end
         16'b0???0???11001000: begin
           g[r]<=xr;
           if(r!=0) flags(|xr);
           finish_op;
         end
         16'b0???1???????????: begin // IC, STC
           ea<=(base==0 ? 18'h680 : g[base])+{11'b0,ir[6:0]};
           cycle_end<=1; state<=HALF;
         end
         16'b0???0??????????1: begin ea<=effective; cycle_end<=1; state<=HALF; end
         16'b0???0?????????10: begin ea<=effective; cycle_end<=1; state<=WORD; end
         16'b0???0???????0100,16'b0???0???????1100: begin
           if(active==5) begin io_check<=1; finish_op; end
           else if(port_no>=32) state<=IO;
           else if(io_write && r==0) finish_op; // parity regeneration
           else if(port_no[4:3]!=grp) begin
             if(io_write) bank[port_no[4:0]]<=g[r]; else g[r]<=bank[port_no[4:0]];
             finish_op;
           end
           else begin
             if(io_write) g[port_no[2:0]]<=g[r]; else g[r]<=g[port_no[2:0]];
             finish_op;
           end
         end
         default: state<=BAD;
       endcase
     end
     HALF: if(ack) begin
       if(balr) begin
         if(r!=0) g[r]<=g[0];
         if(base!=0) g[0]<=g[base];
       end else if(ir[15]) begin
         if(ir[5]) begin
           if(r!=0) g[0]<=g[0]+18'd2;
           g[r]<={ir[1:0],rd};
         end else begin
           if(r!=0) g[r]<=g[0]+18'd2;
           g[0]<={ir[1:0],rd};
         end
       end else if(counted || ir[11]) begin
         if(counted ? !ir[5] : !ir[7]) begin
           if(ir[8]) g[odd][7:0]<=lane; else g[odd][15:8]<=lane;
           if(!counted) begin carry<=~^lane; zero<=!(|lane); end
         end
       end else if(!ir[7]) begin
         g[r]<={2'b0,rd};
         if(r!=0) flags(|rd);
       end
       if(!ir[15] && (counted ? ir[5] : ir[7])) begin
         if(counted || ir[11]) merged<=ea[0] ? {rd[15:8],part} : {part,rd[7:0]};
         else merged<=src[15:0];
         state<=WRITE_HALF;
       end else finish_op;
     end
     WRITE_HALF: if(ack) finish_op;
     WORD: if(ack) begin
       if(ir[7]) begin merged<=src[15:0]; state<=WRITE_WORD; end
       else begin extension<=rd[1:0]; cycle_end<=1; state<=MERGE; end
     end
     WRITE_WORD: if(ack) begin cycle_end<=1; state<=MERGE; end
     MERGE: if(ack) begin
       if(ir[7]) begin merged<={rd[15:2],src[17:16]}; state<=WRITE_X; end
       else begin // L reads X in I2 and bytes 0 and 1 in I3.
         g[r]<={extension,rd};
         if(r!=0) flags(|{extension,rd});
         finish_op;
       end
     end
     WRITE_X: if(ack) finish_op;
     IO: if(io_ack) begin
       if(!io_write) g[r]<=io_in;
       else case(port_no)
         7'h77: begin
           if(io_out[2]) io_check<=0;
           if(testing && io_out[9]) diagnostic<=1;
           if(testing && io_out[8]) diagnostic<=0;
           if(io_out[5]) call3<=0;
           if(io_out[1]) call4<=0;
           if(io_out[0]) svc4<=0;
         end
         7'h79: begin
           if(!io_out[10]) begin
             saved_c[3]<=io_out[9]; saved_z[3]<=io_out[8];
           end
           if(io_out[5]) testing<=1;
           if(io_out[4]) begin testing<=0; bypass<=0; diagnostic<=0; end
           if(testing && !io_out[4] && io_out[3]) bypass<=1;
           if(io_out[2]) bypass<=0;
         end
         7'h7c: call3<=1;
         7'h7d: call4<=1;
         7'h7e: masked<=masked | {io_out[2],io_out[3],io_out[4],io_out[5]};
         7'h7f: masked<=masked & ~{io_out[2],io_out[3],io_out[4],io_out[5]};
         default: ;
       endcase
       // MLM vol. 1 p. 175. Only LOAD leaves the hard stop.
       if(io_write && port_no==7'h70 && !bypass_ccu_check && !bypass) begin
         retire<=1; cycle_end<=1; state<=HALTED;
       end else finish_op;
     end
     default: state<=BAD;
   endcase
 end
endmodule
