`timescale 1ns/1ps

module cs005_tb;
    reg bx, xa, cs1, t01=0, bad, steal, panel, boot, odd;
    reg [1:0] store;
    wire i1b, inhibit0, inhibit1, mem0_n, mem1_n, z0_n, z1_n;
    wire [1:0] mem = ~{mem0_n,mem1_n};
    wire [1:0] z = ~{z0_n,z1_n};
    cs005 dut (
        .w2(~bx), .w10(~xa), .w18(~cs1), .w26(t01), .w34(~store[1]),
        .w42(~store[0]), .w50(bad), .w58(~steal), .w66(panel),
        .w74(boot), .w82(odd), .w401(i1b), .w404(inhibit0), .w405(inhibit1),
        .w507(mem1_n), .w525(z1_n), .w536(mem0_n), .w546(z0_n));

    task sample(input xa_in);
        begin
            xa = xa_in;
            #1 t01=1;
            #1 t01=0;
            #1;
        end
    endtask

    integer i, fetch;
    reg [1:0] expected;
    initial begin
        if ($test$plusargs("wave")) begin
            $dumpfile("build/ald/mbus.vcd");
            $dumpvars(0,cs005_tb);
        end
        // Hold the T input steady while exercising all data selections.
        for (fetch=0; fetch<2; fetch=fetch+1) begin
            sample(fetch[0]);
            sample(0);
            for (i=0; i<512; i=i+1) begin
                {bx,cs1,store,bad,steal,panel,boot,odd}=i[8:0];
                #1;
                expected = fetch ? 2'b11 : 2'b00;
                if (bx && !fetch && !panel) begin
                    expected = 2'b11;
                    if (steal) expected = expected & ~store;
                    if (cs1 && boot) expected = expected & (odd ? 2'b10 : 2'b01);
                end
                if ({i1b,inhibit0,inhibit1} !== {3{fetch[0] && !bad}} ||
                    mem !== (bad ? 2'b00 : expected) ||
                    z !== (bad ? 2'b00 : ~expected))
                    $fatal(1,"CS005 fetch %b vector %h M %b Z %b",fetch[0],i,mem,z);
            end
        end
        $display("PASS CS005 1024 byte-select vectors, bad address and I1.B inhibits");
        $finish;
    end
endmodule
