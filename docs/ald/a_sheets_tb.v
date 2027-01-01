// Volume II interface and panel regression. Run with -s a_sheets_tb.
module a_sheets_tb;
    // Drive one numbered source at a time. Pack the margin outputs in
    // source order so any permutation or missing fanout changes the word.
    reg [1:36] source;
    wire [1:36] a1, a2, a3, m1, m2;
    wire [1:34] a4;
    wire id3, id4;
    aa001 route_a1 (
        .w2(source[1]), .w4(source[2]), .w6(source[3]), .w8(source[4]),
        .w10(source[5]), .w12(source[6]), .w14(source[7]), .w16(source[8]),
        .w18(source[9]), .w20(source[10]), .w22(source[11]), .w24(source[12]),
        .w26(source[13]), .w28(source[14]), .w30(source[15]), .w32(source[16]),
        .w34(source[17]), .w36(source[18]), .w38(source[19]), .w40(source[20]),
        .w42(source[21]), .w44(source[22]), .w46(source[23]), .w48(source[24]),
        .w50(source[25]), .w52(source[26]), .w54(source[27]), .w56(source[28]),
        .w58(source[29]), .w60(source[30]), .w62(source[31]), .w64(source[32]),
        .w66(source[33]), .w68(source[34]), .w70(source[35]), .w72(source[36]),
        .w163(a1[1]), .w165(a1[2]), .w167(a1[3]), .w169(a1[4]),
        .w140(a1[5]), .w142(a1[6]), .w144(a1[7]), .w115(a1[8]),
        .w117(a1[9]), .w119(a1[10]), .w121(a1[11]), .w102(a1[12]),
        .w104(a1[13]), .w106(a1[14]), .w131(a1[15]), .w133(a1[16]),
        .w135(a1[17]), .w137(a1[18]), .w160(a1[19]), .w147(a1[20]),
        .w149(a1[21]), .w151(a1[22]), .w123(a1[23]), .w125(a1[24]),
        .w111(a1[25]), .w113(a1[26]), .w171(a1[27]), .w173(a1[28]),
        .w175(a1[29]), .w177(a1[30]), .w156(a1[31]), .w158(a1[32]),
        .w154(a1[33]), .w129(a1[34]), .w109(a1[35]), .w127(a1[36])
    );
    aa002 route_a2 (
        .w2(source[1]), .w4(source[2]), .w6(source[3]), .w8(source[4]),
        .w10(source[5]), .w12(source[6]), .w14(source[7]), .w16(source[8]),
        .w18(source[9]), .w20(source[10]), .w22(source[11]), .w24(source[12]),
        .w26(source[13]), .w28(source[14]), .w30(source[15]), .w32(source[16]),
        .w34(source[17]), .w36(source[18]), .w38(source[19]), .w40(source[20]),
        .w42(source[21]), .w44(source[22]), .w46(source[23]), .w48(source[24]),
        .w50(source[25]), .w52(source[26]), .w54(source[27]), .w56(source[28]),
        .w58(source[29]), .w60(source[30]), .w62(source[31]), .w64(source[32]),
        .w66(source[33]), .w68(source[34]), .w70(source[35]), .w72(source[36]),
        .w154(a2[1]), .w156(a2[2]), .w158(a2[3]), .w160(a2[4]),
        .w148(a2[5]), .w150(a2[6]), .w152(a2[7]), .w108(a2[8]),
        .w110(a2[9]), .w112(a2[10]), .w114(a2[11]), .w172(a2[12]),
        .w174(a2[13]), .w176(a2[14]), .w125(a2[15]), .w129(a2[16]),
        .w183(a2[17]), .w179(a2[18]), .w127(a2[19]), .w131(a2[20]),
        .w133(a2[21]), .w181(a2[22]), .w122(a2[23]), .w120(a2[24]),
        .w102(a2[25]), .w104(a2[26]), .w106(a2[27]), .w165(a2[28]),
        .w167(a2[29]), .w169(a2[30]), .w141(a2[31]), .w143(a2[32]),
        .w145(a2[33]), .w118(a2[34]), .w116(a2[35]), .w163(a2[36])
    );
    aa003 route_a3 (
        .w2(source[1]), .w4(source[2]), .w6(source[3]), .w8(source[4]),
        .w10(source[5]), .w12(source[6]), .w14(source[7]), .w16(source[8]),
        .w18(source[9]), .w20(source[10]), .w22(source[11]), .w24(source[12]),
        .w26(source[13]), .w28(source[14]), .w30(source[15]), .w32(source[16]),
        .w34(source[17]), .w36(source[18]), .w38(source[19]), .w40(source[20]),
        .w42(source[21]), .w44(source[22]), .w46(source[23]), .w48(source[24]),
        .w50(source[25]), .w52(source[26]), .w54(source[27]), .w56(source[28]),
        .w58(source[29]), .w60(source[30]), .w62(source[31]), .w64(source[32]),
        .w66(source[33]), .w68(source[34]), .w70(source[35]), .w72(source[36]),
        .w155(a3[1]), .w157(a3[2]), .w159(a3[3]), .w161(a3[4]),
        .w141(a3[5]), .w143(a3[6]), .w145(a3[7]), .w116(a3[8]),
        .w118(a3[9]), .w120(a3[10]), .w122(a3[11]), .w180(a3[12]),
        .w182(a3[13]), .w184(a3[14]), .w132(a3[15]), .w134(a3[16]),
        .w136(a3[17]), .w138(a3[18]), .w147(a3[19]), .w149(a3[20]),
        .w151(a3[21]), .w128(a3[22]), .w126(a3[23]), .w109(a3[24]),
        .w102(a3[25]), .w104(a3[26]), .w173(a3[27]), .w166(a3[28]),
        .w171(a3[29]), .w164(a3[30]), .w168(a3[31]), .w124(a3[32]),
        .w175(a3[33]), .w114(a3[34]), .w177(a3[35]), .w130(a3[36])
    );
    aa004 route_a4 (
        .w2(source[1]), .w4(source[2]), .w6(source[3]), .w8(source[4]),
        .w10(source[5]), .w12(source[6]), .w14(source[7]), .w16(source[8]),
        .w18(source[9]), .w20(source[10]), .w22(source[11]), .w24(source[12]),
        .w26(source[13]), .w28(source[14]), .w30(source[15]), .w32(source[16]),
        .w34(source[17]), .w36(source[18]), .w38(source[19]), .w40(source[20]),
        .w42(source[21]), .w44(source[22]), .w46(source[23]), .w48(source[24]),
        .w50(source[25]), .w52(source[26]), .w54(source[27]), .w56(source[28]),
        .w58(source[29]), .w60(source[30]), .w62(source[31]), .w64(source[32]),
        .w66(source[33]), .w68(source[34]), .w170(a4[1]), .w172(a4[2]),
        .w174(a4[3]), .w108(a4[4]), .w110(a4[5]), .w112(a4[6]),
        .w114(a4[7]), .w134(a4[8]), .w136(a4[9]), .w138(a4[10]),
        .w148(a4[11]), .w150(a4[12]), .w129(a4[13]), .w127(a4[14]),
        .w131(a4[15]), .w165(a4[16]), .w158(a4[17]), .w160(a4[18]),
        .w125(a4[19]), .w163(a4[20]), .w117(a4[21]), .w119(a4[22]),
        .w106(a4[23]), .w181(a4[24]), .w102(a4[25]), .w183(a4[26]),
        .w104(a4[27]), .w177(a4[28]), .w140(a4[29]), .w142(a4[30]),
        .w146(a4[31]), .w179(a4[32]), .w144(a4[33]), .w156(a4[34]),
        .w121(id3), .w123(id4)
    );
    am001 route_m1 (
        .w2(source[1]), .w4(source[2]), .w6(source[3]), .w8(source[4]),
        .w10(source[5]), .w12(source[6]), .w14(source[7]), .w16(source[8]),
        .w18(source[9]), .w20(source[10]), .w22(source[11]), .w24(source[12]),
        .w26(source[13]), .w28(source[14]), .w30(source[15]), .w32(source[16]),
        .w34(source[17]), .w36(source[18]), .w38(source[19]), .w40(source[20]),
        .w42(source[21]), .w44(source[22]), .w46(source[23]), .w48(source[24]),
        .w50(source[25]), .w52(source[26]), .w54(source[27]), .w56(source[28]),
        .w58(source[29]), .w60(source[30]), .w62(source[31]), .w64(source[32]),
        .w66(source[33]), .w68(source[34]), .w70(source[35]), .w72(source[36]),
        .w167(m1[1]), .w169(m1[2]), .w171(m1[3]), .w173(m1[4]),
        .w139(m1[5]), .w141(m1[6]), .w143(m1[7]), .w108(m1[8]),
        .w110(m1[9]), .w112(m1[10]), .w114(m1[11]), .w176(m1[12]),
        .w178(m1[13]), .w180(m1[14]), .w116(m1[15]), .w118(m1[16]),
        .w120(m1[17]), .w122(m1[18]), .w161(m1[19]), .w155(m1[20]),
        .w157(m1[21]), .w132(m1[22]), .w134(m1[23]), .w136(m1[24]),
        .w102(m1[25]), .w104(m1[26]), .w106(m1[27]), .w163(m1[28]),
        .w165(m1[29]), .w146(m1[30]), .w148(m1[31]), .w150(m1[32]),
        .w125(m1[33]), .w127(m1[34]), .w129(m1[35]), .w153(m1[36])
    );
    am002 route_m2 (
        .w2(source[1]), .w4(source[2]), .w6(source[3]), .w8(source[4]),
        .w10(source[5]), .w12(source[6]), .w14(source[7]), .w16(source[8]),
        .w18(source[9]), .w20(source[10]), .w22(source[11]), .w24(source[12]),
        .w26(source[13]), .w28(source[14]), .w30(source[15]), .w32(source[16]),
        .w34(source[17]), .w36(source[18]), .w38(source[19]), .w40(source[20]),
        .w42(source[21]), .w44(source[22]), .w46(source[23]), .w48(source[24]),
        .w50(source[25]), .w52(source[26]), .w54(source[27]), .w56(source[28]),
        .w58(source[29]), .w60(source[30]), .w62(source[31]), .w64(source[32]),
        .w66(source[33]), .w68(source[34]), .w70(source[35]), .w72(source[36]),
        .w179(m2[1]), .w177(m2[2]), .w147(m2[3]), .w145(m2[4]),
        .w143(m2[5]), .w125(m2[6]), .w123(m2[7]), .w121(m2[8]),
        .w119(m2[9]), .w186(m2[10]), .w184(m2[11]), .w175(m2[12]),
        .w173(m2[13]), .w171(m2[14]), .w116(m2[15]), .w114(m2[16]),
        .w112(m2[17]), .w110(m2[18]), .w158(m2[19]), .w156(m2[20]),
        .w140(m2[21]), .w138(m2[22]), .w136(m2[23]), .w107(m2[24]),
        .w105(m2[25]), .w103(m2[26]), .w101(m2[27]), .w165(m2[28]),
        .w163(m2[29]), .w154(m2[30]), .w152(m2[31]), .w150(m2[32]),
        .w133(m2[33]), .w131(m2[34]), .w129(m2[35]), .w127(m2[36])
    );

    reg [0:17] pins;
    wire [0:17] crossed, straight, cs;
    ab004 ca(pins, crossed);
    ab004 #(.REMOTE(1)) remote(pins, straight);
    ab008 stage(2'b11, 3'b101, pins, cs);

    reg [0:3] digit;
    reg gate_n, lamp_test, phase_a, phase_b, rail;
    wire [0:7] data;
    ap002 hex_switch(.w2(gate_n), .w12(~gate_n), .d(digit), .e(~digit),
        .w274(data[0]), .w188(data[1]), .w174(data[2]), .w160(data[3]),
        .w146(data[4]), .w132(data[5]), .w118(data[6]), .w104(data[7]));
    wire [0:3] lamps_a, lamps_b;
    ap012 lamps(
        lamp_test, phase_a, phase_b, rail,
        1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0,
        digit[0], digit[1], digit[2], digit[3],
        1'b0, 1'b0, 1'b0, 1'b0, 1'b0, lamps_a, lamps_b);

    wire [3:0] straps;
    wire tie_up;
    aj002 jumpers(digit, straps[0], straps[1], straps[2], straps[3], tie_up);

    integer i;
    initial begin
        for (i = 1; i <= 36; i = i + 1) begin
            source = 0;
            source[i] = 1;
            #1;
            if (a1 !== source || a2 !== source || a3 !== source ||
                m1 !== source || m2 !== source || a4 !== source[1:34] ||
                {id3, id4} !== {2{source[22]}})
                $fatal(1, "AA/AM route from wire %0d", i*2);
        end
        for (i = 0; i < 18; i = i + 1) begin
            pins = 0;
            pins[i] = 1;
            #1;
            if (straight !== pins || crossed[(i < 14) ? (i ^ 1) : i] !== 1'b1)
                $fatal(1, "AB004 row %0d", i);
            if (cs !== {pins[1:3], pins[0], pins[4:5], 1'b1, pins[6:8],
                        1'b0, pins[10:12], 1'b1, pins[14:16]})
                $fatal(1, "AB008 row %0d", i);
        end
        for (i = 0; i < 512; i = i + 1) begin
            {gate_n, lamp_test, phase_a, phase_b, rail, digit} = i;
            #1;
            if (data !== (gate_n ? {4'b0, ~digit} : {digit, 4'b0}))
                $fatal(1, "AP002 gate %b digit %h", gate_n, digit);
            if (lamps_a !== (phase_a && rail ? (lamp_test ? 4'hf : digit) : 0) ||
                lamps_b !== (phase_b && rail ? (lamp_test ? 4'hf : digit) : 0))
                $fatal(1, "AP012 phase or lamp test, vector %d", i);
            if (tie_up !== 1'b1 || (straps & digit) !== digit ||
                (digit == 0 && straps !== 4'bzzzz))
                $fatal(1, "AJ002 jumpers %h", digit);
        end
        $display("PASS Volume II A sheets");
        $finish;
    end
endmodule
