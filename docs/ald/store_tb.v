`timescale 1ns/1ps
// Isolate the SDR selectors and frame cable from instruction execution.
// Each walking bit must survive the round trip, including the X override.
module store_tb;
    reg [17:0] sdr;
    reg gate_x;
    reg [1:0] gate_sense_n;
    wire [15:0] data, write_data, sense;
    wire [1:0] p_n, write_parity, sense_p, sdr_ok;
    ald_store store (
        .force_store_error(1'b0),
        .sdr(sdr), .sdr_p({~^sdr[17:16],~^sdr[15:8],~^sdr[7:0]}),
        .gate_x(gate_x), .inhibit0(1'b0), .inhibit1(1'b0),
        .store_data(data), .store_p_n(p_n), .sdr_error_n(sdr_ok));
    ald_frame_data pins (
        .memory_parity(write_parity), .memory_data(write_data), .store_data(data), .store_p_n(p_n),
        .gate_sense_n(gate_sense_n), .sense(sense), .sense_p(sense_p),
        .write_data(write_data), .write_parity(write_parity));

    integer i, g, mask;
    reg [15:0] expected;
    initial begin
        for (i=0; i<36; i=i+1) begin
            sdr = (18'b1 << (i%18)) ^ {18{i>=18}};
            for (g=0; g<2; g=g+1) begin
                gate_x = g[0];
                expected = gate_x ? {sdr[15:2],sdr[17:16]} : sdr[15:0];
                for (mask=0; mask<4; mask=mask+1) begin
                    gate_sense_n = mask[1:0];
                    #1;
                    if (sdr_ok !== 2'b11 ||
                        sense_p !== {write_parity[0] & ~gate_sense_n[0],write_parity[1] & ~gate_sense_n[1]} ||
                        write_data !== expected ||
                        write_parity !== {~^expected[15:8],~^expected[7:0]} ||
                        sense !== (expected & {{8{!mask[1]}},{8{!mask[0]}}}))
                        $fatal(1,"SDR %h X %b mask %b write %h parity %b sense %h",
                               sdr,gate_x,gate_sense_n,write_data,write_parity,sense);
                end
            end
        end
        $display("PASS 288 SDR to frame and sense loopback vectors");
        $finish;
    end
endmodule
