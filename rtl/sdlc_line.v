// Interface 020 modem controls and SDLC bit engines.
module sdlc_line(
 input clk, load, run, dcd, dsr, cts,
 input dtr_write, dtr_value, output reg dtr,
 input rx, rx_tick, rx_ack,
 output rx_pending, rx_flag, rx_abort, rx_error, output [7:0] rx_data,
 input start, take, done, raw, tx_tick, input [9:0] sdf, input [7:0] pdf,
 output idle, rts, tx, valid
);
 always @(posedge clk)
   if(load) dtr<=0;
   else if(dtr_write) dtr<=dtr_value;

 sdlc_rx receiver(.clk(clk),.reset(load || !dtr || rts),
   .tick(rx_tick && run && dsr && dcd),.rx(rx),.ack(rx_ack),
   .pending(rx_pending),.flag(rx_flag),.aborted(rx_abort),.error(rx_error),.data(rx_data));
 // GC30-3004-6 p.97. Drain the raw tagged opening bits before PDF.
 reg [9:0] prefix;
 wire prefix_active=|prefix[9:1];
 wire serial_idle, serial_valid, serial_tx;
 wire tick=tx_tick && cts && run;
 always @(posedge clk)
   if(load || !dtr || done) prefix<=0;
   else if(start && !rts) prefix<=sdf;
   else if(tick && prefix_active) prefix<={1'b0,prefix[9:1]};
 assign idle=serial_idle && !prefix_active;
 assign tx=prefix_active ? prefix[0] : serial_tx;
 assign valid=prefix_active ? tick : serial_valid;
 sdlc_tx transmitter(.clk(clk),.reset(load || !dtr),
   .start(start),.take(take),.done(done),.pdf(pdf),.raw(raw),.tick(tick),
   .idle(serial_idle),.rts(rts),.tx(serial_tx),.valid(serial_valid));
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
