// Standalone LI-XS6V20 test. Status outputs are active high.
module sram_smoke #(
    parameter ADDRESS_BITS = 18
)(
    input clk, reset_n,
    output [ADDRESS_BITS-1:0] sram_addr,
    inout [15:0] sram_data,
    output sram_ce_n, sram_oe_n, sram_we_n, sram_lb_n, sram_ub_n,
    output reg passed = 0, failed = 0
);
    localparam SETUP=0, ACCESS=1, HOLD=2;
    reg [1:0] state = SETUP;
    reg [2:0] clocks = 0;
    reg [1:0] sweep = 0;
    reg [ADDRESS_BITS-1:0] address = 0;
    wire reading = sweep[0];
    wire active = reset_n && !passed && !failed;
    wire [17:0] address_bits = {{(18-ADDRESS_BITS){1'b0}}, address};
    wire [15:0] pattern = address_bits[15:0] ^
                          {14'b0, address_bits[17:16]} ^ 16'h5aa5 ^
                          {16{sweep[1]}};
    assign sram_addr = address;
    assign sram_ce_n = !active;
    assign sram_oe_n = !active || !reading || state != ACCESS;
    assign sram_we_n = !active || reading || state != ACCESS;
    assign sram_lb_n = !active;
    assign sram_ub_n = !active;
    assign sram_data = active && !reading ? pattern : 16'bz;

    always @(posedge clk) begin
        if (!reset_n) begin
            state <= SETUP;
            clocks <= 0;
            sweep <= 0;
            address <= 0;
            passed <= 0;
            failed <= 0;
        end else if (active) begin
            clocks <= clocks + 1'b1;
            if (clocks == 3'd3) begin
                clocks <= 0;
                case (state)
                    SETUP: state <= ACCESS;
                    ACCESS: begin
                        state <= HOLD;
                        if (reading && sram_data != pattern)
                            failed <= 1;
                    end
                    HOLD: begin
                        state <= SETUP;
                        address <= address + 1'b1;
                        if (&address) begin
                            sweep <= sweep + 1'b1;
                            if (&sweep)
                                passed <= 1;
                        end
                    end
                endcase
            end
        end
    end
endmodule
