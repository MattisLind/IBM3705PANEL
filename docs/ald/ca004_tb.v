// Sweep electrical inputs independently, even complementary source pairs.
module ca004_tb;
    reg [13:0] pins;
    reg t0;
    wire direct_all, direct0, direct1, add01, addx_n, add_all;
    wire and_all, and0, and1, and01, xor_all, sub_n, sub, or_all;
    assign {direct_all, direct0, direct1, add01, addx_n, add_all,
            and_all, and0, and1, and01, xor_all, sub_n, sub, or_all} = pins;

    wire [2:0] ctl_or, ctl_and, ctl_add; // X, 0, 1
    wire minus, plus, complement_n;
    ca004 dut (
        .w2(direct_all), .w8(direct0), .w14(direct1),
        .w20(add01), .w26(addx_n), .w32(add_all),
        .w38(and_all), .w44(and0), .w50(and1), .w56(and01),
        .w62(xor_all), .w68(sub_n), .w74(sub), .w80(or_all), .w86(t0),
        .w146(ctl_or[2]), .w134(ctl_or[1]), .w122(ctl_or[0]),
        .w184(ctl_and[2]), .w171(ctl_and[1]), .w157(ctl_and[0]),
        .w218(ctl_add[2]), .w235(ctl_add[1]), .w225(ctl_add[0]),
        .w210(minus), .w211(plus), .w304(complement_n)
    );

    wire [2:0] direct = {3{direct_all}} | {1'b0, direct0, direct1};
    wire [2:0] expected_or = direct | {3{or_all | xor_all}};
    wire [2:0] expected_and = direct | {3{and_all | xor_all}} |
                              {1'b0, and0 | and01, and1 | and01};
    wire [10:0] held = {ctl_or, ctl_and, ctl_add, minus, plus};
    reg [10:0] saved;
    integer i;

    task check_live;
        begin
            if (dut.w102 !== ~expected_and[1] || dut.w111 !== ~expected_and[0] ||
                dut.w202 !== !(|expected_and || or_all) ||
                complement_n !== (!sub && (xor_all || dut.w202)))
                $fatal(1, "CA004 AB/AC/AD/BF pins %h", pins);
        end
    endtask

    initial begin
        pins = 0;
        t0 = 0;
        #1;
        if (held !== 11'bx) $fatal(1, "PH startup");
        for (i = 0; i < 16384; i = i + 1) begin
            t0 = 1;
            #1;
            pins = i;
            #1;
            check_live;
            saved = {expected_or, expected_and, ~addx_n,
                     {2{add01 | add_all}}, sub_n, ~sub_n};
            if (held !== saved) $fatal(1, "CA004 track %h", pins);
            t0 = 0;
            #1;
            pins = ~pins;
            #1;
            check_live;
            if (held !== saved) $fatal(1, "CA004 hold %h", pins);
        end
        $display("PASS CA004 all 16384 input combinations, track and hold");
        $finish;
    end
endmodule
