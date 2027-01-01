`timescale 1ns/1ps
module c_sheets_tb;
    integer i;
    reg [5:0] sar, size;
    wire address_ok;
    cm002 limits (
        .w2(1'b1), .w7(size[4]), .w12(size[3]), .w17(size[2]),
        .w22(size[1]), .w27(1'b0), .w32(size[5]), .w37(sar[4]),
        .w42(sar[5]), .w47(1'b0), .w52(size[0]), .w57(1'b0),
        .w62(sar[3]), .w67(sar[2]), .w72(sar[1]), .w77(sar[0]),
        .w307(address_ok)
    );

    reg [2:0] bids;
    reg sample, grant;
    wire instruction, csb, ch1, ch2;
    cp001 steal (
        .w2(bids[1]), .w8(bids[0]), .w14(bids[2]),
        .w20(~sample), .w26(~grant), .w32(1'b0), .w38(1'b0),
        .w44(1'b0), .w50(1'b1), .w56(1'b0), .w62(1'b0),
        .w68(1'b1), .w74(1'b0), .w80(1'b0), .w510(instruction),
        .w547(ch2), .w554(ch1), .w564(csb)
    );

    reg test_pin, t0_n, t2_n, phase_a_n, phase_b_n, ipl;
    wire bid_n, started_n, complete_n;
    cp007 timer (
        .w2(1'b1), .w11(t0_n), .w20(t2_n), .w29(1'b1), .w38(1'b1),
        .w47(1'b0), .w56(test_pin), .w65(phase_a_n), .w74(phase_b_n),
        .w83(ipl), .w305(bid_n), .w438(started_n), .w515(complete_n)
    );
    task timer_sample(input a);
        begin
            phase_a_n = ~a;
            phase_b_n = a;
            #1 t0_n = 0;
            #1 t0_n = 1;
            #1 t2_n = 0;
            #1 t2_n = 1;
            #1;
        end
    endtask

    reg [6:0] address;
    reg [2:0] key;
    reg write_n;
    wire [2:0] k0,k1,k2,k3;
    cv021 low_keys (
        .w2(address[4]), .w10(address[3]), .w18(address[2]),
        .w26(address[1]), .w34(address[0]), .w42(address[6:5]!=0),
        .w50(address[6:5]!=1), .w58(key[2]), .w66(key[1]), .w74(key[0]),
        .w82(write_n), .w213(k1[2]), .w218(k1[1]), .w223(k1[0]),
        .w239(k0[2]), .w244(k0[1]), .w249(k0[0])
    );
    cv031 high_keys (
        .w2(address[4]), .w10(address[3]), .w18(address[2]),
        .w26(address[1]), .w34(address[0]), .w42(address[6:5]!=2),
        .w50(address[6:5]!=3), .w58(key[2]), .w66(key[1]), .w74(key[0]),
        .w82(write_n), .w213(k3[2]), .w218(k3[1]), .w223(k3[0]),
        .w239(k2[2]), .w244(k2[1]), .w249(k2[0])
    );
    function [2:0] pattern(input [6:0] addr);
        pattern = addr[2:0] ^ addr[5:3] ^ {addr[6],2'b00};
    endfunction

    reg [1:0] page;
    reg ros_n;
    wire [3:0] sel;
    wire [7:0] data;
    cw011 decode (
        .w2(ros_n), .w6(1'b0), .w10(1'b0), .w14(1'b0), .w18(1'b0),
        .w22(1'b0), .w26(1'b0), .w30(1'b0), .w34(1'b0), .w38(1'b0),
        .w42(data[7]), .w46(data[6]), .w50(data[5]), .w54(data[4]),
        .w58(data[3]), .w62(data[2]), .w66(data[1]), .w70(data[0]),
        .w74(1'b0), .w78(page[1]), .w82(page[0]),
        .w232(sel[0]), .w225(sel[1]), .w212(sel[2]), .w215(sel[3])
    );
    reg [7:0] offset;
    cw012 normal (
        .w2(sel[3]), .w9(sel[2]), .w16(sel[1]), .w23(sel[0]),
        .w30(offset[7]), .w37(offset[6]), .w44(offset[5]), .w51(offset[4]),
        .w58(offset[3]), .w65(offset[2]), .w72(offset[1]), .w79(offset[0]),
        .w483(data[7]), .w475(data[6]), .w467(data[5]), .w404(data[4]),
        .w366(data[3]), .w370(data[2]), .w374(data[1]), .w378(data[0])
    );

    reg [4:0] level_n;
    reg enable_n, value;
    wire carry_n, zero_n;
    cz004 zero (
        .w2(enable_n), .w9(level_n[0]), .w16(level_n[1]), .w23(level_n[2]),
        .w30(level_n[3]), .w37(level_n[4]), .w44(1'b1), .w51(1'b1),
        .w58(1'b0), .w65(~value), .w72(value), .w79(1'b0), .w86(1'b1),
        .w210(zero_n)
    );
    cz005 carry (
        .w2(enable_n), .w8(level_n[0]), .w14(level_n[1]), .w20(level_n[2]),
        .w26(level_n[3]), .w32(level_n[4]), .w38(1'b1), .w44(1'b1),
        .w50(1'b0), .w56(1'b0), .w62(value), .w68(~value), .w74(1'b1),
        .w80(1'b1), .w210(carry_n)
    );

    reg [7:0] byte_in;
    reg parity_error;
    wire parity_bit;
    cr008 parity (
        .w2(1'b1), .w9(1'b1), .w16(~parity_error), .w23(1'b1),
        .w30(byte_in[7]), .w37(byte_in[6]), .w44(byte_in[5]), .w51(byte_in[4]),
        .w58(byte_in[3]), .w65(byte_in[2]), .w72(byte_in[1]), .w79(byte_in[0]),
        .w104(parity_bit)
    );

    reg [2:0] reg_num;
    reg read_cycle;
    wire in70,in71_n,in72_n,in73,in74_n,out73,out77_n;
    cq004 ports (
        .w2(reg_num!=7), .w11(reg_num!=0), .w20(reg_num!=1), .w29(reg_num!=2),
        .w38(reg_num!=3), .w47(reg_num!=4), .w56(1'b0), .w65(read_cycle),
        .w74(~read_cycle), .w83(1'b0), .w117(in71_n), .w125(in70),
        .w133(in74_n), .w141(in73), .w149(in72_n), .w203(out77_n), .w210(out73)
    );

    reg [4:0] cycle_n;
    wire any_i_n, useful, i1_n,i2_n,i3_n,cs1_n,cs2;
    cs006 cycles (
        .w2(1'b1), .w8(1'b1), .w14(1'b0), .w20(1'b0), .w26(1'b1),
        .w32(cycle_n[0]), .w38(cycle_n[1]), .w44(cycle_n[2]),
        .w50(cycle_n[3]), .w56(cycle_n[4]), .w62(1'b1), .w68(1'b1),
        .w74(1'b1), .w80(1'b1), .w86(1'b1), .w146(useful), .w156(any_i_n),
        .w187(cs1_n), .w241(i3_n), .w247(i2_n), .w253(i1_n), .w277(cs2)
    );

    reg alt, panel_n, bootstrap_n;
    wire normal_n,alternate_n;
    cu009 bootstrap (.w2(alt), .w12(panel_n), .w22(bootstrap_n),
                     .w205(alternate_n), .w208(normal_n));

    initial begin
        for (i=0; i<512; i=i+1) begin
            {parity_error,byte_in}=i; #1;
            if ((^{byte_in,parity_bit}) !== ~parity_error) $fatal(1,"CR008 parity %d",i);
        end
        for (i=0; i<16; i=i+1) begin
            {read_cycle,reg_num}=i; #1;
            if ({~in74_n,in73,~in72_n,~in71_n,in70} !==
                (read_cycle ? (5'b1 << reg_num) : 5'b0)) $fatal(1,"CQ004 input %d",i);
            if (out73 !== (i==3) || ~out77_n !== (i==7)) $fatal(1,"CQ004 output %d",i);
        end
        for (i=0; i<32; i=i+1) begin
            cycle_n=~i; #1;
            if ({cs2,~cs1_n,~i3_n,~i2_n,~i1_n} !== i[4:0] ||
                any_i_n !== (i[2:0]==0) || useful !== (i!=0)) $fatal(1,"CS006 %d",i);
        end
        for (i=0; i<8; i=i+1) begin
            {alt,panel_n,bootstrap_n}=i; #1;
            if ({~alternate_n,~normal_n} !==
                (bootstrap_n ? 2'b00 : (alt && !panel_n ? 2'b10 : 2'b01)))
                $fatal(1,"CU009 %d",i);
        end

        for (i=0; i<4096; i=i+1) begin
            {sar,size}=i;
            #1;
            if (address_ok !== (sar < size)) $fatal(1,"CM002 %d / %d",sar,size);
        end
        sample=0; grant=0;
        for (i=0; i<8; i=i+1) begin
            bids=i; #1 sample=1; #1 sample=0;
            #1 bids=0; #1 grant=1; #1 grant=0;
            #1;
            if ({csb,ch1,ch2,instruction} !==
                (i[2] ? 4'b1000 : i[1] ? 4'b0100 : i[0] ? 4'b0010 : 4'b0001))
                $fatal(1,"CP001 bids %b",i[2:0]);
        end
        t0_n=1; t2_n=1; ipl=1; test_pin=1;
        #2 test_pin=0; ipl=0;
        for (i=0; i<10; i=i+1) begin
            timer_sample(0);
            timer_sample(1);
            if (bid_n !== (i%5!=0) || complete_n !== (i%5!=4) || started_n !== 0)
                $fatal(1,"CP007 sample %d",i);
        end
        write_n=1;
        for (i=0; i<128; i=i+1) begin
            address=i; key=pattern(i); #1 write_n=0; #1 write_n=1;
        end
        for (i=127; i>=0; i=i-1) begin
            address=i; #1;
            if ({k3,k2,k1,k0} !== ({9'b0,pattern(i)} << (3*address[6:5])))
                $fatal(1,"CV021/CV031 address %d",i);
        end
        ros_n=0;
        for (i=0; i<1024; i=i+1)
            normal.ros[i]=i[7:0] ^ {i[9:8],6'b0};
        for (i=0; i<1024; i=i+1) begin
            {page,offset}=i; #1;
            if (sel !== (4'b1 << page) || data !== normal.ros[i])
                $fatal(1,"CW011/CW012 address %d",i);
        end
        ros_n=1; #1;
        if (data !== 0) $fatal(1,"ROS gate");
        enable_n=1;
        for (i=0; i<5; i=i+1) begin
            level_n=~(5'b1 << i); value=i[0];
            #1 enable_n=0; #1 enable_n=1; #1;
        end
        for (i=4; i>=0; i=i-1) begin
            level_n=~(5'b1 << i); #1;
            if ({zero_n,carry_n} !== {~i[0],i[0]}) $fatal(1,"CZ level %d",i+1);
        end
        $display("PASS C sheets");
        $finish;
    end
endmodule
