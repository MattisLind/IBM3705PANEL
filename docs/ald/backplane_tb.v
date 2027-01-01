`timescale 1ns/1ps
module backplane_tb;
    reg [17:0] entry;
    reg [15:0] data;
    reg capture;
    wire [17:0] sar;
    wire [17:1] frame;
    wire [15:0] sense, op, written;
    integer i;
    ald_backplane #(.ROM_FILE("")) dut (
        .osc_8mhz(1'b0), .power_reset(1'b0), .test_reset(1'b0),
        .load_button(1'b0), .reset_button(1'b0), .sample_a(1'b0), .sample_b(1'b0),
        .set_sar(capture), .gate_indata_n(1'b1), .adapter_address(entry),
        .channel_ipl(1'b0), .frame_address(frame), .sar(sar),
        .store_data(~data), .memory_data(data), .set_op(capture),
        .write_data(written), .sense(sense), .op(op));
    initial begin
        for (i=0; i<18; i=i+1) begin
            capture=1;
            entry=18'b1 << i;
            data=16'b1 << i;
            #5;
            if (sar !== entry || frame !== entry[17:1])
                $fatal(1,"address %h SAR %h frame %h",entry,sar,frame);
            if (sense !== data || written !== ~data || op !== data)
                $fatal(1,"data %h sense %h written %h OP %h",data,sense,written,op);
            capture=0;
            #1;
            data=~data;
            entry=~entry;
            #5;
            if (op !== ~data || sar !== ~entry) $fatal(1,"hold failed at bit %d",i);
        end
        $display("PASS backplane address, store, sense and OP");
        $finish;
    end
endmodule
