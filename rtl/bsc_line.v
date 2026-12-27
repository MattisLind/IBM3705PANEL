// One Type 2 BSC bit service. SDF belongs to the ICW, not a second FIFO.
// SY27-0107-6 II B-410, B-420. IBM SDF 9 and PDF 7 leave first.
module bsc_line(
 input clk, load, visit, restart, ascii,
 input [3:0] pcf, input [9:0] sdf, input [7:0] pdf,
 input dtr, cts, rx, rx_tick, tx_tick,
 output reg rts, output tx, valid,
 output reg [3:0] next_pcf, output reg [9:0] next_sdf,
 output [7:0] assembled, output reg receive, transfer, turnaround
);
 // The compare window must contain eight actual samples after a new hunt.
 reg [2:0] filled;
 wire hunt=pcf==4 || pcf==5;
 wire sample=rx_tick && dtr;
 wire drain=pcf==12 || pcf==13;
 wire transmit=pcf==9 || pcf==10;
 wire tag=sdf==1;
 assign assembled={rx,sdf[9:3]};
 assign valid=visit && tx_tick && rts && cts && (transmit || (drain && !tag && |sdf));
 assign tx=!valid || (tag ? pdf[0] : sdf[0]);
 always @(posedge clk) begin
   if(load || restart) filled<=0;
   else if(visit) begin
     if(!hunt) filled<=0;
     else if(sample && !(&filled)) filled<=filled+1'b1;
   end
   if(load) rts<=0;
   else if(visit) begin
     if(pcf==15 || !dtr) rts<=0;
     else if(pcf==8) rts<=1;
     else if(pcf==12 && (tag || sdf==0)) rts<=0;
   end
 end
 always @* begin
   next_pcf=pcf; next_sdf=sdf;
   receive=0; transfer=0; turnaround=0;
   if(sample && (hunt || pcf==7)) begin
     next_sdf={rx,sdf[9:1]};
     if(hunt && &filled && assembled==(ascii ? 8'h16 : 8'h32)) begin
       next_pcf=7; next_sdf=10'h080;
     end else if(pcf==7 && sdf[0]) begin
       receive=1; next_sdf=10'h080;
     end
   end
   if(pcf==8 && rts && cts) next_pcf=9;
   if(valid) begin
     next_sdf={1'b0,sdf[9:1]};
     if(tag) begin
       // Tag service sends the first PDF bit in this very interval.
       next_sdf={3'b001,pdf[7:1]}; transfer=1;
     end
   end
   if(drain && (tag || sdf==0)) begin
     next_sdf=0;
     if(pcf==13 || !cts) begin
       next_pcf=5; turnaround=1;
     end
   end
 end
endmodule
