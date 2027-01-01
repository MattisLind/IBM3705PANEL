// Single-port synchronous word store. Keep the two IBM odd parity bits
// with their data so a diagnostic write survives subsequent accesses.
module ald_ram #(parameter integer WORDS=65536) (
    input wire clk, reset, frame_call, frame_mem_reset, frame_store_new,
    input wire [17:1] frame_address,
    input wire [15:0] write_data,
    input wire [1:0] write_parity,
    output reg [15:0] sense,
    output reg [1:0] read_parity,
    output reg address_error
);
    localparam integer ADDR_BITS = WORDS > 1 ? $clog2(WORDS) : 1;
    wire [ADDR_BITS-1:0] index = frame_address[ADDR_BITS:1];
    reg [17:0] words [0:WORDS-1];
    // Hold the original response even when C overwrites the same word.
    // Neither reset clears RAM. The frame reset only inhibits calls.
    always @(posedge clk) begin
        if (reset) begin
            address_error <= 0;
            {read_parity,sense} <= {2'b11,16'h0};
        end else if (frame_call && !frame_mem_reset) begin
            if ({15'b0,frame_address} < WORDS) begin
                if (frame_store_new)
                    words[index] <= {write_parity,write_data};
                else
                    {read_parity,sense} <= words[index];
            end else begin
                address_error <= 1;
                if (!frame_store_new)
                    {read_parity,sense} <= 18'bx;
            end
        end
    end
endmodule
