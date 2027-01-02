`timescale 1ns/1ps
module smi_sram_tb;
    reg [5:0] sa = 63;
    reg soe_n = 1, swe_n = 1;
    reg [15:0] drive = 'z;
    wire [15:0] sd, sram_data;
    wire [17:0] sram_addr;
    wire sram_ce_n, sram_oe_n, sram_we_n, sram_lb_n, sram_ub_n;
    smi_sram dut(.*);
    assign sd = drive;
    reg [15:0] mem [0:262143];
    assign #(10,10,0) sram_data = !sram_ce_n && !sram_oe_n ?
                                  mem[sram_addr] : 16'bz;
    always @(posedge sram_we_n)
        if (!sram_ce_n) mem[sram_addr] <= sram_data;

    task automatic wr(input [5:0] a, input [15:0] d);
        begin
            sa = a; drive = d; #15;
            if (a == 2 && sram_data !== d) $fatal(1,"setup");
            swe_n = 0; #30;
            if ({sram_ce_n,sram_lb_n,sram_ub_n,sram_we_n,sram_oe_n}
                !== (a == 2 ? 5'b00001 : 5'b11111)) $fatal(1,"write controls");
            swe_n = 1; #10;
            if (a == 2 && sram_data !== d) $fatal(1,"hold");
            drive = 'z; #10;
        end
    endtask
    task automatic rd(input [5:0] a, input [15:0] expected);
        begin
            sa = a; #15; soe_n = 0; #30;
            if (sd !== expected) $fatal(1,"SA=%d got %h expected %h",a,sd,expected);
            if ({sram_ce_n,sram_lb_n,sram_ub_n,sram_oe_n,sram_we_n}
                !== (a == 2 ? 5'b00001 : 5'b11111)) $fatal(1,"read controls");
            soe_n = 1; #10;
            if (sd !== 16'bz || !sram_we_n || !sram_oe_n) $fatal(1,"idle");
        end
    endtask
    integer i, pass;
    initial begin
        rd(0,0); rd(1,0);
        for (pass=0; pass<2; pass=pass+1)
            for (i=0; i<8; i=i+1) begin
                wr(1,16'hfffc | (i>>1));
                wr(0,i[0] ? 16'hffff : 0);
                rd(1,i>>1); rd(0,i[0] ? 16'hffff : 0);
                if (sram_addr !== {i[2:1],{16{i[0]}}}) $fatal(1,"address");
                if (!pass) wr(2,16'ha55a ^ i);
                else rd(2,16'ha55a ^ i);
            end
        for (i=3; i<64; i=i+1) begin
            wr(i,0); rd(i,16'bz);
        end
        rd(2,16'ha55d);
        $display("PASS smi_sram"); $finish;
    end
endmodule
