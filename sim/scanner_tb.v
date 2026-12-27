// Port-level Type 2 tests. IBM page numbers in docs/type2-bsc.md.
module scanner_tb #(parameter FRAMING=0);
 reg clk=0,load=0,scanner_run=1,csb1_present=1,waiting=0;
 reg [2:0] level=3;
 reg io_req=0,io_write=0;
 reg [6:0] port_no=0;
 reg [17:0] io_out=0;
 wire [17:0] readback;
 wire scanner_check,service,csb1,entering_l2;
 reg line20_dcd=1,line20_dsr=1,line20_cts=1,line20_rx=1,line20_rx_tick=0,line20_bit_tick=0;
 wire line20_dtr,line20_rts,line20_tx,line20_tx_valid;
 reg line23_dcd=1,line23_dsr=1,line23_cts=0,line23_bit_tick=0,b_rx=1,b_tick=0;
 wire line23_dtr,b_rts,b_valid,b_tx,line23_new_sync;
 wire [4:0] line23_clock_mode;
 scanner dut(.*);
 integer errors=0, spacing=73;
 task cycle;
   begin #1 clk=1; #1 clk=0; end
 endtask
 task settle;
   repeat(70) cycle;
 endtask
 task check(input ok,input [8*52-1:0] msg);
   if(ok!==1) begin $display("FAIL %s at %t",msg,$time); errors=errors+1; end
 endtask
 task put(input [6:0] p,input [15:0] v);
   begin io_req=1;io_write=1;port_no=p;io_out=v;cycle;io_req=0;io_write=0;cycle;end
 endtask
 task get(input [6:0] p,input [15:0] v);
   begin
     io_req=1;port_no=p;#1;
     if(readback!=={2'b0,v}) begin
       $display("FAIL L%0d IN %h expected %h got %h",level,p,v,readback); errors=errors+1;
     end
     cycle; io_req=0;cycle;
   end
 endtask
 task enter(input [15:0] addr);
   begin check(service,"missing L2"); level=2;cycle;get('h40,addr);end
 endtask
 task leave_l2;
   begin level=3;cycle;end
 endtask
 task snap;
   begin leave_l2;put('h40,'h846);end
 endtask
 task init;
   begin
     load=1;cycle;load=0;level=3;settle;
     line23_dsr=1;line23_dcd=1;line23_cts=0;
     snap;put('h46,'h38);put('h45,'hc1);settle;
     check(line23_dtr,"set mode");
     check(line23_clock_mode==24,"mode clock bits");enter('h846);put('h44,'hf000);leave_l2;
   end
 endtask
 task sample(input v);
   begin b_tick=1;b_rx=v;cycle;b_tick=0;repeat(spacing-1) cycle;end
 endtask
 task send(input [7:0] v);
   integer k;
   for(k=0;k<8;k=k+1) sample(v[k]);
 endtask
 task emit(input [9:0] v,input integer n);
   integer k;
   for(k=0;k<n;k=k+1) begin
     line23_bit_tick=1;#1;check(b_valid && b_tx==v[k],"serial bit or gap");
     cycle;line23_bit_tick=0;repeat(spacing-1) cycle;
   end
 endtask
 task start_tx(input [9:0] sdf,input [7:0] pdf);
   begin
     put('h46,sdf);put('h44,'h4000|pdf);put('h45,'hc8);settle;
     check(b_rts && !service,"RTS before CTS");
     line23_bit_tick=1;#1;check(!b_valid && b_tx,"mark while waiting");cycle;line23_bit_tick=0;
     line23_cts=1;settle;snap;get('h45,'hc900|(sdf>>2));
     check(!service,"early PDF request");
   end
 endtask
 integer i,j,seed;
 reg [7:0] syn,control,ch;
 // DLE STX, apparent EOT and selection, escaped DLE, bare ETX, fill and end.
 localparam [127:0] transparent = 128'h100237606040402d10100310321003ff;
 initial if(FRAMING) begin
   seed=3705;
   for(i=0;i<32;i=i+1) begin
     init;
     syn=i[4] ? 'h16 : 'h32;
     control=(i[4] ? 'hd4 : 'hc4)+i[3];
     spacing=i==31 ? 5208 : i==30 ? 2604 : i[0] ? 73 : 4;
     put('h45,control);settle;
     repeat(i%8) sample(1);
     send(syn);settle;snap;get('h45,{control[7:4],4'h7,8'h20});check(!service,"first SYN");
     for(j=0;j<6;j=j+1) begin
       ch=j==0 && !i[1] ? 8'h37 : j<2 ? syn : $random(seed);
       send(ch);settle;enter('h846);get('h44,'h4800|ch);
       put('h44,'h4000);leave_l2;
       if(j==0 && !i[1]) begin
         put('h45,control);settle;send(syn);settle;check(!service,"program re-hunt");
       end
     end
   end
   spacing=70;init;put('h45,'hc5);send('hff);send('h33);check(!service,"false phase");
   sample(0);init;put('h45,'hc5);
   for(i=1;i<8;i=i+1) sample((8'h32>>i)&1);
   snap;port_no='h45;#1;check(readback[11:8]==5 && !service,"synthetic leading zero");
   send('h32);send('h32);enter('h846);get('h44,'h4832);
   put('h44,'h4000);leave_l2;line23_dcd=0;settle;snap;get('h44,0);get('h45,'hc720);
   line23_dcd=1;line23_dsr=0;settle;snap;get('h44,'h1800);
   line23_dsr=1;send('h37);enter('h846);get('h44,'h1837);
   // The scanner must deliver all octets unchanged, including escapes.
   init;put('h45,'hc5);send('h32);
   send('h32);enter('h846);get('h44,'h4832);put('h44,'h4000);leave_l2;
   for(j=0;j<16;j=j+1) begin
     ch=transparent[127-8*j -: 8];
     send(ch);enter('h846);get('h44,'h4800|ch);
     put('h44,'h4000);leave_l2;
   end
   // Abort during a framed octet. Subsequent fragments cannot finish it.
   sample(1);sample(0);sample(1);init;put('h45,'hc4);
   repeat(5) sample(1);
   send('hff);check(!service,"partial octet survived LOAD");
   if(errors) $fatal(1,"%0d framing failures",errors);
   $display("BSC LCD C/D PCF 4/5, offsets, reset, carrier and seed 3705 passed");$finish;
 end else begin
   init;put('h46,0);put('h45,'hc1);settle;check(!line23_dtr,"DTR follows SDF4");
   init;line23_dsr=0;put('h45,'hc2);settle;check(!service,"DCD alone");
   line23_dcd=0;line23_dsr=1;settle;enter('h846);get('h44,'h4000);get('h45,'hc40e);
   put('h44,'h4000);leave_l2;line23_dsr=0;settle;snap;get('h44,0);get('h45,'hc40e);
   put('h45,'hc5);settle;snap;get('h44,'h1000);get('h45,'hc50e);
   check(!service,"modem check alone is not interrupt go");
   line23_dsr=1;put('h44,'h1000);settle;snap;get('h44,0);
   line23_dcd=1;put('h45,'hcf);settle;check(!line23_dtr && !service && !line23_clock_mode,"disable wait");
   line23_dsr=0;settle;check(!service,"disable wait carrier");
   line23_dcd=0;settle;enter('h846);get('h45,'hc00e);
   put('h44,'h4000);put('h45,'hc1);leave_l2;settle;check(line23_dtr && service,"reenable");

   init;put('h45,'hc5);send('h32);snap;get('h45,'hc720);check(!service,"silent SYN");
   send('h32);send('h41);send('h42);enter('h846);get('h44,'h2842);
   put('h44,'h2000);send('h43);get('h44,'h2842);get('h40,'h846);
   check(service,"second IN 40 consumed next request");leave_l2;enter('h846);get('h44,'h4843);
   put('h44,'h4000);leave_l2;
   send('h44);level=2;cycle;send('h45);get('h40,'h846);get('h44,'h4844);
   leave_l2;settle;enter('h846);get('h44,'h2845);
   put('h44,'h2000);send('h46);send('h47);leave_l2;enter('h846);get('h44,'h2847);

   init;start_tx('h355,'h32);emit('h155,9);check(!service,"tag itself not sent");
   emit(0,1);enter('h846);get('h44,'h4832);get('h45,'hc926);leave_l2;
   emit('h19,7);emit('h32,8);emit('h32,8);enter('h846);get('h44,'h2832);
   put('h44,'h205a);leave_l2;emit('h5a,1);enter('h846);get('h44,'h485a);
   put('h44,'h4000);put('h45,'hcc);leave_l2;emit('h2d,7);
   check(!b_rts && !service,"C waits for CTS off");line23_cts=0;settle;enter('h846);get('h45,'hc500);
   put('h44,'h4000);leave_l2;send('h32);send('h37);enter('h846);get('h44,'h4837);
   init;put('h46,'h30);put('h45,'hc1);settle;enter('h846);
   check(line23_clock_mode==16,"business machine clock mode");leave_l2;
   start_tx('h1aa,'haa);emit('haa,8);emit('haa,1);enter('h846);
   put('h44,'h40aa);put('h45,'hca);leave_l2;emit('h55,7);check(line23_new_sync,"A new sync");emit('haa,1);enter('h846);
   put('h44,'h4032);put('h45,'hc9);leave_l2;emit('h55,7);check(!line23_new_sync,"9 clears new sync");emit('h32,1);enter('h846);
   put('h44,'h4032);leave_l2;emit('h19,7);emit('h32,1);enter('h846);
   put('h44,'h4000);put('h45,'hcd);leave_l2;emit('h19,7);
   check(b_rts && service,"D retains RTS");enter('h846);get('h45,'hc500);
   put('h44,'h4000);leave_l2;send('h32);send('h61);
   enter('h846);get('h44,'h4861);check(b_rts,"D receive while RTS asserted");
   init;start_tx('h1aa,'h32);emit(2,2);line23_cts=0;settle;snap;get('h44,'h1832);
   repeat(3) begin
     line23_bit_tick=1;#1;check(!b_valid && b_tx && b_rts,"CTS outage mark");
     cycle;line23_bit_tick=0;settle;
   end
   check(!service,"CTS loss alone requested L2");
   line23_cts=1;put('h44,'h1032);settle;snap;get('h44,'h0832);
   emit('h2a,6);emit('h32,8);enter('h846);get('h44,'h4832);leave_l2;
   load=1;cycle;check(!b_rts && !b_valid && !line23_dtr,"TX reset");

   // The transmitter must run even before L2 entry, and continue
   // through IN 40 without a replacement OUT 44.
   init;start_tx('h1a5,'h69);emit('ha5,8);emit('h69,8);emit('h69,8);
   level=2;cycle;emit('h69,8);get('h40,'h846);get('h44,'h2869);
   emit('h69,8);leave_l2;enter('h846);get('h44,'h2869);
   put('h44,'h203c);leave_l2;emit('h3c,8);enter('h846);get('h44,'h483c);
   // A check clears interlock, survives an unrelated reset mask and
   // suppresses interlock when the next character requests service.
   line23_dsr=0;settle;snap;get('h44,'h183c);line23_dsr=1;
   put('h44,'h403c);emit('h3c,1);enter('h846);get('h44,'h183c);
   put('h44,'h103c);snap;get('h44,'h083c);
   init;line23_dsr=0;put('h46,'h1aa);put('h45,'hd8);settle;snap;
   get('h44,'h1800);get('h45,'hd86a);check(!service,"DSR loss waiting CTS");
   line23_dsr=1;line23_cts=1;put('h44,'h1016);settle;
   emit('haa,8);emit('h16,8);enter('h846);get('h44,'h4816);
   // Last receive bit and a program store collide. Bit service commits
   // first, then OUT 45 must preserve the new PDF and tag.
   init;put('h45,'hc5);send('h32);
   for(i=0;i<7;i=i+1) sample(0);
   b_tick=1;b_rx=1;io_write=1;io_req=1;port_no='h45;io_out='hc0;cycle;
   b_tick=0;io_req=0;io_write=0;settle;enter('h846);get('h44,'h4880);get('h45,'hc020);
   // Verify that replacement also works after IN 40, before OUT 44.
   init;put('h45,'hc5);send('h32);send('h11);enter('h846);
   send('h22);send('h33);get('h44,'h4811);leave_l2;enter('h846);
   get('h44,'h2833);put('h44,'h2000);leave_l2;
   send('h44);enter('h846);get('h44,'h4844);

   init;put('h45,'hc5);send('h32);send(1);level=2;cycle;
   put('h40,'h840);put('h46,'h38);put('h45,'h81);settle;
   get('h44,'h4801);put('h40,'h846);get('h40,'h846);settle;
   check(service && line20_dtr,"other line during L2");leave_l2;enter('h840);
   put('h44,'h417e);put('h46,'h1aa);put('h45,'h98);leave_l2;settle;settle;
   for(i=0;i<16;i=i+1) begin
     line20_bit_tick=1;#1;check(line20_tx_valid && line20_tx==((16'h7eaa>>i)&1),"SDLC prefix and PDF");
     b_rx=i==1;b_tick=1;cycle;b_tick=0;line20_bit_tick=0;settle;
   end
   snap;get('h44,'h2800);
   // SDLC continues to repeat an unserviced PDF while BSC owns L2.
   settle;put('h40,'h840);get('h44,'h2d7e);
   for(i=0;i<8;i=i+1) begin
     line20_bit_tick=1;#1;check(line20_tx_valid && line20_tx==((8'h7e>>i)&1),"SDLC repeat");
     cycle;line20_bit_tick=0;settle;
   end
   if(errors) $fatal(1,"%0d scanner failures",errors);
   $display("Type 2 modem, ICW, wire and concurrent service passed");$finish;
 end
endmodule
