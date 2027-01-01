// DCD and two MREG banks. The scan omits the label on weight 16.
// Use address bit w2. A disabled bank releases the logical DOT to zero.
module ald_store_keys (
    input wire [4:0] address,
    input wire [2:0] data,
    input wire write_n, low_n, high_n,
    output wire [2:0] low_data, high_data
);
    reg [2:0] low [0:31], high [0:31];
    always @(negedge write_n) begin
        if (!low_n) low[address] <= data;
        if (!high_n) high[address] <= data;
    end
    assign low_data = low_n ? 3'b000 : low[address];
    assign high_data = high_n ? 3'b000 : high[address];
endmodule
