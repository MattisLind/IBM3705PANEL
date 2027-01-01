// Drive raw opcode-register polarities into the ALD interconnect.
module alu_decode_sheets_tb;
    reg [15:0] op = 0;
    reg t0 = 0;
    reg i1_cd_n = 1;
    ald_opcode dut (.op(op), .t0(t0), .i1_cd_n(i1_cd_n));
    integer n;
    initial begin
        for (n = 0; n < 65536; n = n + 1) begin
            op = n[15:0];
            #1;
            if (dut.decode.cd002_w103 !== ((op & 16'hf800) == 16'ha800)) $fatal(1,"B %h", op);
            if (dut.decode.cd002_w112 !== ((op & 16'hf800) != 16'h9800)) $fatal(1,"BCL %h", op);
            if (dut.decode.cd002_w131 !== ((op & 16'hf800) != 16'h8800)) $fatal(1,"BZL %h", op);
            if (dut.decode.cd002_w149 !== ((op & 16'hf880) == 16'hb880)) $fatal(1,"BCT %h", op);
            if (dut.decode.cd001_w309 !== (op == 16'hb840)) $fatal(1,"EXIT %h", op);
            if (dut.decode.cd003_w237 !== ((op & 16'h88ff) == 16'h0040)) $fatal(1,"BALR %h", op);
        end
        op = 16'h7004;
        #1;
        if (dut.decode.cd003_w461 !== 1 || dut.decode.cd003_w467 !== 0 || dut.decode.cd004_w212 !== 0)
            $fatal(1,"OUT through CD003/CD004");
        op = 16'h717c;
        #1;
        if (dut.decode.cd003_w461 !== 0 || dut.decode.cd003_w467 !== 1 || dut.decode.cd004_w212 !== 0)
            $fatal(1,"IN through CD003/CD004");
        for (n = 0; n < 8; n = n + 1) begin
            op = n << 4;
            #1;
            if ({dut.decode.ca003_w117, dut.decode.ca003_w115, dut.decode.ca003_w113, dut.decode.ca003_w111,
                 dut.decode.ca003_w109, dut.decode.ca003_w107, dut.decode.ca003_w105, dut.decode.ca003_w103}
                !== (8'hff ^ (8'h01 << n)))
                $fatal(1,"CA003 BB decoder for field %d", n);
        end

        // The XOR control tracks the decode during T0 and holds when T0 ends.
        i1_cd_n = 0;
        t0 = 1;
        op = 16'hc000;
        #1;
        if ({dut.decode.ca003_w204, dut.decode.ca003_w216, dut.decode.ca003_w305} !== 3'b101)
            $fatal(1,"XRI control during T0");
        if ({dut.decode.ca004_w146, dut.decode.ca004_w184} !== 2'b11)
            $fatal(1,"XRI must enable both byte X controls");
        t0 = 0;
        op = 16'hd000;
        #1;
        if ({dut.decode.ca003_w204, dut.decode.ca003_w216, dut.decode.ca003_w305} !== 3'b011)
            $fatal(1,"ORI decode while XOR control is held");
        if ({dut.decode.ca004_w146, dut.decode.ca004_w184, dut.decode.ca004_w304} !== 3'b110)
            $fatal(1,"CA004 held controls and live ORI complement");
        t0 = 1;
        #1;
        if (dut.decode.ca003_w305 !== 0)
            $fatal(1,"XOR control did not track when T0 resumed");

        $display("65536 opcode vectors, IN/OUT, CA003 decoder and T0 hold checked");
        $finish;
    end
endmodule
