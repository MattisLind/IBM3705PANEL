`timescale 1ns/1ps
// Same bus drives a 128 KiB and a 256 KiB installation. The former
// must reject bit 17 instead of aliasing the low half of storage.
module ald_ram_tb;
    reg clk=0, reset=1, frame_call=0, frame_mem_reset=0, frame_store_new=0;
    reg [17:1] frame_address=0;
    reg [15:0] write_data=0;
    reg [1:0] write_parity=0;
    wire address_error, full_error;
    wire [15:0] sense, full_sense;
    wire [1:0] read_parity, full_parity;
    ald_ram half_frame(.*);
    ald_ram #(.WORDS(131072)) full_frame(
        .address_error(full_error), .sense(full_sense), .read_parity(full_parity), .*);
    task automatic sample;
        begin
            #2 clk=1;
            #2 clk=0;
            if (full_error !== 0) $fatal(1,"full frame rejected %h",frame_address);
        end
    endtask
    initial begin
        sample();
        reset=0;
        frame_address='hffff;
        frame_store_new=1;
        frame_call=1;
        write_data='h1234;
        write_parity=~{~^write_data[15:8],~^write_data[7:0]}; // intentional diagnostic bits
        sample();
        frame_store_new=0;
        sample();
        if (address_error !== 0 || {read_parity,sense} !== {write_parity,write_data})
            $fatal(1,"last word or parity mismatch");
        frame_store_new=1;
        write_data='h5678;
        frame_call=0;
        sample();
        frame_call=1;
        frame_mem_reset=1;
        sample();
        frame_mem_reset=0;
        reset=1;
        sample();
        reset=0;
        frame_store_new=0;
        sample();
        if (sense !== 'h1234 || full_sense !== 'h1234) $fatal(1,"unqualified write or reset cleared RAM");
        frame_address='h1ffff;
        frame_store_new=1;
        sample();
        if (address_error !== 1 || full_sense !== 'h1234) $fatal(1,"bounds or response hold");
        frame_store_new=0;
        reset=1;
        sample();
        if (address_error !== 0) $fatal(1,"reset did not clear range error");
        reset=0;
        sample();
        if (address_error !== 1 || sense !== 16'bx || full_sense !== 'h5678)
            $fatal(1,"out-of-range read or high word alias");
        frame_address='hffff;
        sample();
        if (address_error !== 1 || sense !== 'h1234 || full_sense !== 'h1234)
            $fatal(1,"high write aliased low storage or fault lost");
        $display("PASS RAM bounds, reset retention, write qualification, response hold and diagnostic parity");
        $finish;
    end
endmodule
