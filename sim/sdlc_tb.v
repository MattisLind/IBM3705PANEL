module sdlc_tb;
 reg clk=0, reset=1, start=0, take=0, done=0, raw=0, tick=0;
 reg [7:0] pdf;
 wire tx,valid,idle,rts,pending,flag,aborted,error;
 wire [7:0] data;
 reg ack=0;
 sdlc_tx sender(clk,reset,start,take,done,raw,tick,pdf,idle,rts,tx,valid);
 sdlc_rx receiver(clk,reset,valid,tx,ack,pending,flag,aborted,error,data);
 integer bits=0;
 task cycle;
   begin
     #1;
     if(valid) bits=bits+1;
     clk=1; #1; clk=0; #1;
   end
 endtask
 task send;
   input [7:0] value;
   input bypass;
   begin
     pdf=value; raw=bypass; take=1; cycle; take=0;
     if(idle || valid) $fatal(1,"serializer advanced without clock enable");
     tick=1;
     while(!idle) cycle;
     tick=0;
   end
 endtask
 task consume;
   input [7:0] expected;
   input is_flag;
   begin
     if(!pending || aborted || error || flag!=is_flag || (!flag && data!=expected))
       $fatal(1,"bad receive event");
     cycle;
     if(!pending) $fatal(1,"event dropped before grant");
     ack=1; cycle; ack=0;
     if(pending) $fatal(1,"acknowledge failed");
   end
 endtask
 initial begin
   cycle; reset=0; start=1; cycle; start=0;
   if(!rts || !idle || !tx) $fatal(1,"initial state");
   send(126,1); consume(0,1);
   send(8'hff,0); consume(255,0);
   send(8'h03,0); consume(3,0);
   send(126,1); consume(0,1);
   if(bits!=34) $fatal(1,"stuffing across octet boundary");
   send(255,1);
   if(!pending || !aborted) $fatal(1,"abort not recognized");
   ack=1; cycle; ack=0;
   send(126,1); consume(0,1);
   send(1,0); send(2,0);
   if(!pending || !error) $fatal(1,"missing overrun");
   reset=1; cycle; reset=0;
   if(pending || rts || !idle || error) $fatal(1,"reset");
   start=1; cycle; start=0;
   send(126,1); consume(0,1);
   send(126,0); consume(126,0);
   done=1; cycle;
   if(rts) $fatal(1,"turnaround");
   $display("SDLC stuffing, flags, abort, overrun and reset passed");
   $finish;
 end
 initial #10000 $fatal(1,"timeout");
endmodule
