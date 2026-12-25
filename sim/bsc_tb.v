module bsc_tb;
 reg clk=0, reset=1, tick=0, rx=0, ack=0;
 wire pending;
 wire [7:0] data;
 bsc_rx dut(.*);
 task cycle;
   begin #1 clk=1; #1 clk=0; end
 endtask
 task send(input [7:0] ch);
   integer i;
   begin
     tick=1;
     for(i=0;i<8;i=i+1) begin rx=ch[i]; cycle; end
     tick=0;
   end
 endtask
 task consume(input [7:0] expected);
   begin
     if(pending!==1 || data!==expected) $fatal(1,"bad character");
     ack=1; cycle; ack=0;
     if(pending!==0) $fatal(1,"stale request");
   end
 endtask
 initial begin
   cycle; reset=0;
   send('hff); send('h33);
   if(pending) $fatal(1,"false sync");
   tick=1; cycle; cycle; cycle;
   send('h32); consume('h32);
   send('h32); consume('h32);
   send('h37); send('hff); consume('h37);
   send('h37);
   if(pending) $fatal(1,"overrun did not lose sync");
   send('h32); consume('h32);
   send('h02); reset=1; cycle; reset=0;
   send('h03);
   if(pending) $fatal(1,"accepted truncated block");
   send('h32); consume('h32); send('hff); consume('hff);
   $display("BSC SYN, overrun, reset and recovery passed");
   $finish;
 end
endmodule
