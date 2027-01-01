`timescale 1ns/1ps
module d_sheets_tb;
    reg [2:0] a, b;
    reg cin;
    wire prop_n, cout_n, cout, gen_n;
    dh017 lookahead (~b[2], ~b[1], ~b[0], ~a[2], ~a[1], ~a[0], ~cin,
                     prop_n, cout_n, cout, gen_n);
    wire [1:0] sum0, sum1;
    wire xor0;
    df008 upper (1'b0, 1'b0, 1'b1, cin, cin, b[0], b[1], a[0],
                 sum1[1], sum0[1], xor0, sum0[0], sum1[0]);
    wire [1:0] low0, low1;
    wire lowxor;
    df009 lower (1'b0, 1'b0, 1'b1, 1'b1, 1'b0, b[0], b[0], a[0],
                 low1[1], low0[1], lowxor, low1[0], low0[0]);
    reg [4:0] addr;
    reg wr_n, gate_y_n, load, reset, inhibit;
    reg [2:0] data;
    wire [2:0] held;
    wire b0, b1, tie_up;
    df002 ls (
        .w2(inhibit), .w6(~addr[4]), .w10(~addr[3]), .w14(~addr[2]),
        .w18(wr_n), .w22(~addr[1]), .w26(~addr[0]), .w30(1'b1), .w34(1'b0),
        .w38(1'b1), .w42(1'b0), .w46(gate_y_n), .w50(reset),
        .w54(1'b1), .w58(1'b0), .w62(1'b1), .w66(1'b0), .w70(1'b0),
        .w74(data[1]), .w78(data[0]), .w82(load), .w86(data[2]),
        .w311(held[2]), .w314(held[1]), .w317(held[0]),
        .w404(b0), .w425(b1), .w452(tie_up)
    );
    wire [17:0] pins;
    reg [17:0] pattern;
    ds003 connector (
        pattern[0], pattern[1], pattern[2], pattern[3], pattern[4], pattern[5],
        pattern[6], pattern[7], pattern[8], pattern[9], pattern[10], pattern[11],
        pattern[12], pattern[13], pattern[14], pattern[15], pattern[16], pattern[17],
        pins[13], pins[11], pins[9], pins[8], pins[7], pins[6],
        pins[17], pins[16], pins[14], pins[12], pins[10], pins[15],
        pins[5], pins[4], pins[3], pins[2], pins[1], pins[0]
    );
    reg [1:0] select_n;
    reg set_z, set_tar, set_sar, gate_tar_n;
    wire [4:2] z_n, y_n, sar, tar_n, sar_n;
    wire nonzero;
    dh014 zreg (
        .w2(1'b0), .w7(set_z), .w12(select_n[1]), .w62(select_n[0]),
        .w22(1'b1), .w37(1'b1), .w52(1'b1),
        .w27(1'b0), .w42(1'b1), .w57(1'b1),
        .w17(1'b1), .w32(1'b0), .w47(1'b1),
        .w67(1'b0), .w72(1'b0), .w77(1'b1),
        .w212(z_n[2]), .w219(z_n[3]), .w237(z_n[4]), .w304(nonzero)
    );
    dh011 transfer (z_n, 3'b110, 3'b000, 3'b000, set_tar, set_sar,
                    ~gate_tar_n, 1'b1, 1'b1, gate_tar_n, tar_n, y_n, sar, sar_n);
    reg set_op, set_sdr, gate_z_n;
    wire [2:0] op, sdr;
    dn001 storage (
        .w2(gate_z_n), .w12(set_sdr), .w22(set_op),
        .w32(z_n[2]), .w42(z_n[3]), .w52(z_n[4]),
        .w62(1'b0), .w72(1'b0), .w82(1'b0),
        .w344(op[0]), .w314(op[1]), .w305(op[2]),
        .w337(sdr[0]), .w330(sdr[1]), .w323(sdr[2])
    );
    reg [3:0] total;
    integer i, pass;
    initial begin
        for (i = 0; i < 128; i = i + 1) begin
            {a,b,cin} = i[6:0];
            total = a + b + cin;
            #1;
            if ({cout,cout_n,prop_n,gen_n} !==
                {total[3],~total[3],~&(a ^ b),({1'b0,a} + b < 8)})
                $fatal(1,"lookahead %d",i);
            if ({sum0[1],~sum0[0]} !== a[0] + b[0] + cin ||
                {sum1[1],~sum1[0]} !== a[0] + b[1] + cin ||
                {low0[1],~low0[0]} !== a[0] + b[0] ||
                {low1[1],~low1[0]} !== a[0] + b[0] + 1'b1 ||
                {xor0,lowxor} !== {2{a[0] ^ b[0]}})
                $fatal(1,"ALU %d",i);
        end
        for (i = 0; i < 18; i = i + 1) begin
            pattern = 18'b1 << i;
            #1;
            if (pins !== pattern) $fatal(1,"connector %d",i);
        end
        wr_n = 1; gate_y_n = 1; load = 0; reset = 0; inhibit = 0;
        for (pass = 0; pass < 2; pass = pass + 1) begin
            for (i = 0; i < 32; i = i + 1) begin
                addr = i[4:0];
                data = pass ? addr[4:2] : addr[2:0];
                #1 wr_n = 0;
                #1 wr_n = 1;
            end
            load = 1;
            for (i = 0; i < 32; i = i + 1) begin
                addr = i[4:0];
                #1;
                if (held !== (pass ? addr[4:2] : addr[2:0]))
                    $fatal(1,"local store %d",i);
            end
            load = 0;
        end
        inhibit = 1; data = 0; #1 wr_n = 0; #1 wr_n = 1;
        load = 1; #1;
        if (held !== 7) $fatal(1,"write inhibit");
        gate_y_n = 0; #1;
        if ({held,b0,b1,tie_up} !== 6'b101011) $fatal(1,"Y and forced error");
        load = 0; #1 gate_y_n = 1; #1;
        if (held !== 5) $fatal(1,"B hold");
        reset = 1; #1;
        if (held !== 7) $fatal(1,"B reset");
        set_z = 1; set_tar = 1; set_sar = 1; gate_tar_n = 0;
        set_op = 1; set_sdr = 1; gate_z_n = 0;
        for (i = 0; i < 4; i = i + 1) begin
            select_n = ~i[1:0];
            #1;
            if (~z_n !== i[2:0] || nonzero !== (i != 0) ||
                tar_n !== z_n || y_n !== z_n || sar !== i[2:0] ||
                sar_n !== z_n || op !== i[2:0] || sdr !== i[2:0])
                $fatal(1,"Z path %d",i);
        end
        set_z = 0; set_sar = 0; set_op = 0;
        #1 select_n = 3; gate_tar_n = 1; gate_z_n = 1;
        #1;
        if (~z_n !== 3'b011 || sar !== 3 || y_n !== 3'b001 || op !== 3 || sdr !== 0)
            $fatal(1,"independent register holds");
        $display("D sheet checks passed");
        $finish;
    end
endmodule
