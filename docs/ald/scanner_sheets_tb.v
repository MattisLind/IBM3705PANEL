`timescale 1ns/1ps
module scanner_sheets_tb;
    reg t0,t2,inhibit;
    wire c0,c1_n,c2,c3,c4,c5,c7,check;
    cx011 phases (
        .w2(1'b1), .w12(inhibit), .w22(t0), .w32(t2), .w42(1'b0),
        .w304(c0), .w504(c1_n), .w411(c2), .w119(c3), .w317(c4),
        .w518(c5), .w424(c7), .w525(check)
    );
    wire [7:0] phase = {c7,phases.w216,c5,c4,c3,c2,~c1_n,c0};
    task tick;
        begin
            #1 t2=1; #1 t2=0;
            #1 t0=1; #1 t0=0;
            #1;
        end
    endtask

    reg reset, clock;
    wire [3:0] count;
    wire bit6_n;
    cx005 counter (
        .w2(reset), .w12(clock), .w204(count[0]), .w304(count[1]),
        .w504(count[2]), .w214(bit6_n)
    );
    assign count[3]=~bit6_n;

    reg [3:0] select_reg;
    reg [8:0] data;
    reg write;
    wire [8:0] result;
    cx008 pri_regs (
        .w2(write), .w8(select_reg[0]), .w14(select_reg[1]),
        .w20(select_reg[2]), .w26(select_reg[3]),
        .w32(data[8]), .w38(data[7]), .w44(data[6]), .w50(data[5]),
        .w56(data[4]), .w62(data[3]), .w68(data[2]), .w74(data[1]), .w80(data[0]),
        .w213(result[8]), .w158(result[7]), .w243(result[6]), .w188(result[5]),
        .w143(result[4]), .w228(result[3]), .w173(result[2]), .w128(result[1]),
        .w113(result[0])
    );

    integer i;
    initial begin
        // Suppress injection for eight T2/T0 pairs to flush unknown PHs.
        inhibit=1; t0=0; t2=0;
        repeat (8) tick();
        if (phase !== 0 || check !== 1) $fatal(1,"CX011 flush %b",phase);
        inhibit=0;
        for (i=0; i<32; i=i+1) begin
            tick();
            if (phase !== (8'b1 << (i%8)) || check !== 0)
                $fatal(1,"CX011 cycle %d: %b",i,phase);
        end
        clock=0; reset=1; #2 reset=0;
        for (i=1; i<=192; i=i+1) begin
            #1 clock=1; #1 clock=0;
            if (count !== i[3:0]) $fatal(1,"CX005 count %d",i);
            if (i>=48 && count==0 &&
                !$onehot({counter.w513,counter.w531,counter.w320}))
                $fatal(1,"CX005 group %d",i/16);
        end
        write=0;
        for (i=0; i<4; i=i+1) begin
            select_reg=4'b1 << i; data=9'h155 ^ (9'h31 << i);
            #1 write=1; #1 write=0;
        end
        for (i=3; i>=0; i=i-1) begin
            select_reg=4'b1 << i; #1;
            if (result !== (9'h155 ^ (9'h31 << i))) $fatal(1,"CX008 bank %d",i);
        end
        $display("PASS scanner sheets");
        $finish;
    end
endmodule
