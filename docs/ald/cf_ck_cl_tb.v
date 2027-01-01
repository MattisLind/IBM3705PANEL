// Volume II CF, CK and CL reference tests. Stimulus indices are
// printed input wire numbers. Probe outputs by their sheet names.
module cf_ck_cl_tb;
    reg [86:0] constant_in;
    cf002 cf002_dut (
        .w2(constant_in[2]), .w6(constant_in[6]), .w10(constant_in[10]), .w14(constant_in[14]),
        .w18(constant_in[18]), .w22(constant_in[22]), .w26(constant_in[26]), .w30(constant_in[30]),
        .w34(constant_in[34]), .w38(constant_in[38]), .w42(constant_in[42]), .w46(constant_in[46]),
        .w50(cf004_dut.w109), .w54(cf004_dut.w131), .w58(cf004_dut.w204), .w62(cf004_dut.w214),
        .w66(constant_in[66]), .w70(constant_in[70]), .w74(constant_in[74]), .w78(constant_in[78]),
        .w82(constant_in[82]), .w86(constant_in[86])
    );

    reg [86:0] select_in;
    cf004 cf004_dut (
        .w2(select_in[2]), .w9(select_in[9]), .w16(select_in[16]), .w23(select_in[23]),
        .w30(select_in[30]), .w37(select_in[37]), .w44(select_in[44]), .w51(select_in[51]),
        .w58(cf002_dut.w104), .w65(select_in[65]), .w72(select_in[72]), .w79(select_in[79]),
        .w86(select_in[86])
    );

    reg [77:0] sdr;
    cf003 cf003_dut (
        .w2(sdr[2]), .w5(sdr[5]), .w8(sdr[8]), .w11(sdr[11]),
        .w14(sdr[14]), .w17(sdr[17]), .w20(sdr[20]), .w23(sdr[23]),
        .w26(sdr[26]), .w29(sdr[29]), .w32(sdr[32]), .w35(sdr[35]),
        .w38(sdr[38]), .w41(sdr[41]), .w44(sdr[44]), .w47(sdr[47]),
        .w50(sdr[50]), .w53(sdr[53]), .w56(sdr[56]), .w59(sdr[59]),
        .w62(sdr[62]), .w65(sdr[65]), .w68(sdr[68]), .w71(sdr[71]),
        .w74(sdr[74]), .w77(sdr[77])
    );

    reg [80:0] inject;
    ck001 ck001_dut (
        .w2(inject[2]), .w8(inject[8]), .w14(inject[14]), .w20(inject[20]),
        .w26(inject[26]), .w32(inject[32]), .w38(inject[38]), .w44(inject[44]),
        .w50(inject[50]), .w56(inject[56]), .w62(inject[62]), .w68(inject[68]),
        .w74(inject[74]), .w80(inject[80])
    );

    reg [80:0] parity;
    ck003 ck003_dut (
        .w2(parity[2]), .w5(parity[5]), .w8(parity[8]), .w11(parity[11]),
        .w14(parity[14]), .w17(parity[17]), .w20(parity[20]), .w23(parity[23]),
        .w26(parity[26]), .w29(parity[29]), .w32(parity[32]), .w35(parity[35]),
        .w38(parity[38]), .w41(parity[41]), .w44(parity[44]), .w47(parity[47]),
        .w50(parity[50]), .w53(parity[53]), .w56(parity[56]), .w59(parity[59]),
        .w62(parity[62]), .w65(parity[65]), .w68(parity[68]), .w71(parity[71]),
        .w74(parity[74]), .w77(parity[77]), .w80(parity[80])
    );

    reg [87:0] fault;
    ck006 ck006_dut (
        .w2(fault[2]), .w7(fault[7]), .w12(fault[12]), .w17(fault[17]),
        .w22(fault[22]), .w27(fault[27]), .w32(fault[32]), .w37(fault[37]),
        .w42(fault[42]), .w47(fault[47]), .w52(fault[52]), .w57(fault[57]),
        .w62(fault[62]), .w67(fault[67]), .w72(fault[72]), .w77(fault[77]),
        .w82(fault[82]), .w87(fault[87])
    );

    reg [71:0] request;
    ck007 ck007_dut (
        .w2(request[2]), .w5(request[5]), .w8(request[8]), .w11(request[11]),
        .w14(request[14]), .w17(request[17]), .w20(request[20]), .w23(request[23]),
        .w26(request[26]), .w29(request[29]), .w32(request[32]), .w35(request[35]),
        .w38(request[38]), .w41(request[41]), .w44(request[44]), .w47(request[47]),
        .w50(request[50]), .w53(request[53]), .w56(request[56]), .w59(request[59]),
        .w62(request[62]), .w65(request[65]), .w68(request[68]), .w71(request[71])
    );

    reg [80:0] r1;
    cl001 cl001_dut (
        .w2(r1[2]), .w8(r1[8]), .w14(r1[14]), .w20(r1[20]),
        .w26(r1[26]), .w32(r1[32]), .w38(r1[38]), .w44(r1[44]),
        .w50(r1[50]), .w56(r1[56]), .w62(r1[62]), .w68(r1[68]),
        .w74(r1[74]), .w80(r1[80])
    );

    reg [86:0] r2;
    cl003 cl003_dut (
        .w2(r2[2]), .w9(r2[9]), .w16(r2[16]), .w23(r2[23]),
        .w30(r2[30]), .w37(r2[37]), .w44(r2[44]), .w51(r2[51]),
        .w58(r2[58]), .w65(r2[65]), .w72(r2[72]), .w79(r2[79]),
        .w86(r2[86])
    );

    reg [82:0] select_ls;
    cl002 cl002_dut (
        .w2(select_ls[2]), .w6(select_ls[6]), .w10(select_ls[10]), .w14(select_ls[14]),
        .w18(select_ls[18]), .w22(select_ls[22]), .w26(select_ls[26]), .w30(select_ls[30]),
        .w34(select_ls[34]), .w38(select_ls[38]), .w42(select_ls[42]), .w46(select_ls[46]),
        .w50(select_ls[50]), .w54(cl001_dut.w132), .w58(cl001_dut.w104), .w62(cl003_dut.w172),
        .w66(cl003_dut.w152), .w70(cl003_dut.w132), .w74(select_ls[74]), .w78(select_ls[78]),
        .w82(select_ls[82])
    );

    reg [62:0] branch;
    cl005 cl005_dut (
        .w2(branch[2]), .w4(branch[4]), .w6(branch[6]), .w8(branch[8]),
        .w10(branch[10]), .w12(branch[12]), .w14(branch[14]), .w16(branch[16]),
        .w18(branch[18]), .w20(branch[20]), .w22(branch[22]), .w24(branch[24]),
        .w26(branch[26]), .w28(branch[28]), .w30(branch[30]), .w32(branch[32]),
        .w34(branch[34]), .w36(branch[36]), .w38(branch[38]), .w40(branch[40]),
        .w42(branch[42]), .w44(branch[44]), .w46(branch[46]), .w48(branch[48]),
        .w50(branch[50]), .w52(branch[52]), .w54(branch[54]), .w56(branch[56]),
        .w58(branch[58]), .w60(branch[60]), .w62(branch[62])
    );

    wire [0:7] forced = {cf002_dut.w353, cf002_dut.w346, cf002_dut.w339,
                         cf002_dut.w332, cf002_dut.w325, cf002_dut.w318,
                         cf002_dut.w311, cf002_dut.w304};
    wire [2:0] address = ~{cl002_dut.w143, cl002_dut.w135, cl002_dut.w104};
    // Active-high summaries in clock, OP, SDR, SAR, indata, X, 0, 1, level order.
    wire [8:0] errors = ~{ck006_dut.w571, ck006_dut.w115, ck006_dut.w581,
                          ck006_dut.w125, ck006_dut.w133, ck006_dut.w424,
                          ck006_dut.w545, ck006_dut.w503, ck006_dut.w466};
    reg [8:0] expected;
    integer i;
    initial begin
        // CF002 BC selects a bit. CF004 AC selects the byte.
        constant_in = '1;
        select_in = '1;
        constant_in[2] = 0;
        constant_in[30] = 0;
        for (i = 0; i < 16; i = i + 1) begin
            {select_in[79], constant_in[78], constant_in[82], constant_in[86]} = ~i[3:0];
            #1;
            if (forced !== (8'h80 >> i) || cf004_dut.w204 !== i[3] ||
                cf004_dut.w105 !== ~i[3]) $fatal(1, "constant %d", i);
        end
        constant_in[2] = 1;
        #1;
        if (cf004_dut.w204 !== 0 || forced !== 0) $fatal(1, "constant off");

        sdr = '1;
        {sdr[35], sdr[38], sdr[50]} = 0;
        #1;
        if ({cf003_dut.w111, cf003_dut.w304, cf003_dut.w332} !== 3'b000)
            $fatal(1, "SDR gates");
        sdr[62] = 0;
        #1;
        if ({cf003_dut.w111, cf003_dut.w304, cf003_dut.w332,
             cf003_dut.w504, cf003_dut.w532} !== 5'b11100)
            $fatal(1, "SDR inhibit");

        // Program output 78, arm at AX, fire on I2, remember at CD.
        inject = '1;
        {inject[50], inject[62], inject[68], inject[74], inject[80]} = 0;
        #1;
        inject[50] = 1;
        inject[2] = 0;
        #1;
        if ({ck001_dut.w180, ck001_dut.w216, ck001_dut.w317} !== 3'b001)
            $fatal(1, "arm output 78");
        inject[2] = 1;
        inject[8] = 0;
        #1;
        inject[8] = 1;
        {inject[32], inject[20], inject[56], inject[14], inject[44]} = 0;
        #1;
        if ({ck001_dut.w207, ck001_dut.w317, ck001_dut.w339, ck001_dut.w348,
             ck001_dut.w360, ck001_dut.w374, ck001_dut.w504} !== 7'b0011001)
            $fatal(1, "fire output 78");

        parity = '1;
        #1;
        parity[5] = 0;
        parity[17] = 0;
        parity[59] = 1;
        parity[65] = 0;
        #1;
        parity[17] = 1;
        #1;
        parity[59] = 0;
        parity[65] = 1;
        parity[20] = 0;
        #1;
        if ({ck003_dut.w302, ck003_dut.w349, ck003_dut.w337} !== 3'b110)
            $fatal(1, "ALU error capture");
        parity[14] = 0;
        parity[47] = 0;
        #1;
        if ({ck003_dut.w253, ck003_dut.w185, ck003_dut.w169} !== 3'b011)
            $fatal(1, "SAR X parity");

        // Clear all latches, trip one source, then try a second fault.
        for (i = 2; i <= 87; i = i + 5) begin
            if (i != 72) begin
                fault = '1;
                #1;
                fault[72] = 0;
                #1;
                if (ck006_dut.w203 !== 1) $fatal(1, "check reset");
                fault[i] = 0;
                #1;
                if (ck006_dut.w203 !== 0 || $countones(ck006_dut.captured) != 1)
                    $fatal(1, "check source %d", i);
                case (i)
                    2, 7, 67: expected = 9'b100000000; // clocks
                    12: expected = 9'b000101000; // SAR X
                    17: expected = 9'b000100100; // SAR 0
                    22: expected = 9'b001000100; // SDR 0
                    27: expected = 9'b010000100; // OP 0
                    32: expected = 9'b000100010; // SAR 1
                    37: expected = 9'b001000010; // SDR 1 or X
                    42: expected = 9'b010000010; // OP 1
                    47: expected = 9'b000001000; // ALU X
                    52: expected = 9'b000000100; // ALU 0
                    57: expected = 9'b000000010; // ALU 1
                    62: expected = 9'b000000001; // program check
                    77: expected = 9'b000011000; // indata X
                    82: expected = 9'b000010100; // indata 0
                    87: expected = 9'b000010010; // indata 1
                    default: $fatal(1, "unexpected input %d", i);
                endcase
                if (errors !== expected) $fatal(1, "error groups for %d", i);
                fault[i] = 1;
                fault[i == 2 ? 7 : 2] = 0;
                #1;
                if (errors !== expected || $countones(ck006_dut.captured) != 1)
                    $fatal(1, "first check lost %d", i);
            end
        end
        request = '1;
        {request[35], request[38], request[41], request[50], request[71]} = 0;
        #1;
        if (ck007_dut.w404 !== 1) $fatal(1, "spurious check");
        request[44] = 0;
        request[65] = 0;
        #1;
        if ({ck007_dut.w304, ck007_dut.w404} !== 0) $fatal(1, "program check");

        select_ls = '1;
        {select_ls[74], select_ls[78], select_ls[82]} = 0;
        r1 = '1;
        r2 = '1;
        for (i = 0; i < 8; i = i + 1) begin
            // R2, I1 XC and RR instruction.
            r2[9] = 0;
            r2[51] = 0;
            {r2[72], r2[79], r2[65]} = ~i[2:0];
            #1;
            if (address !== i[2:0] || cl002_dut.w204 !== (i != 0))
                $fatal(1, "R2 register %d", i);
            r2 = '1;
            // R1, I1 CD and group 1.
            r1[8] = 0;
            r1[50] = 0;
            select_ls[6] = 0;
            select_ls[34] = 0;
            {r1[74], r1[80], select_ls[38]} = ~i[2:0];
            #1;
            if (address !== i[2:0]) $fatal(1, "R1 register %d", i);
            r1 = '1;
            select_ls[6] = 1;
        end

        // BB/BCT uses the zero condition sampled during T1.
        branch = '1;
        {branch[24], branch[32], branch[44], branch[46], branch[56]} = 0;
        #1;
        branch[20] = 0;
        #1;
        branch[58] = 0;
        branch[8] = 0;
        #1;
        if ({cl005_dut.w303, cl005_dut.w503} !== 2'b10)
            $fatal(1, "held nonzero branch");
        branch[20] = 1;
        #1;
        if ({cl005_dut.w303, cl005_dut.w503} !== 2'b01)
            $fatal(1, "zero branch");
        $display("PASS CF, CK and CL reference checks");
        $finish;
    end
endmodule
