// Single write/read test at word address zero.
module sram_data_test (
    input clk, reset_n,
    output [17:0] sram_addr,
    inout [15:0] sram_data,
    output sram_ce_n, sram_oe_n, sram_we_n, sram_lb_n, sram_ub_n,
    output reg led = 0, failed = 0,
    output reg done = 0,
    output reg [16:0] tested = 0, errors = 0,
    output reg [15:0] first_expected = 0, first_actual = 0, error_bits = 0
);
    localparam WRITE_SETUP = 0, WRITE_PULSE = 1, WRITE_HOLD = 2,
               TURNAROUND = 3, READ_ACCESS = 4, READ_RELEASE = 5, STARTUP = 6;
    reg [2:0] state = STARTUP;
    reg [15:0] startup_clocks = 0;
    reg write_drive = 0, write_pulse = 0, read_enable = 0;
    reg chip_enable = 0;
    reg [1:0] clocks = 0;
    wire active = reset_n && !done;
    localparam [15:0] PATTERN = 16'haaaa;

    assign sram_addr = 18'b0;
    assign sram_ce_n = !(active && chip_enable);
    assign sram_lb_n = sram_ce_n;
    assign sram_ub_n = sram_ce_n;
    assign sram_we_n = !(active && write_pulse);
    assign sram_oe_n = !(active && read_enable);
    assign sram_data = active && write_drive ? PATTERN : 16'bz;

    always @(posedge clk) begin
        if (!reset_n) begin
            state <= STARTUP;
            startup_clocks <= 0;
            write_drive <= 0;
            write_pulse <= 0;
            read_enable <= 0;
            chip_enable <= 0;
            clocks <= 0;
            led <= 0;
            failed <= 0;
            done <= 0;
            tested <= 0;
            errors <= 0;
            first_expected <= 0;
            first_actual <= 0;
            error_bits <= 0;
        end else if (active) begin
            case (state)
                STARTUP: begin
                    startup_clocks <= startup_clocks + 1'b1;
                    if (&startup_clocks) begin
                        state <= WRITE_SETUP;
                        write_drive <= 1;
                        chip_enable <= 1;
                    end
                end
                WRITE_SETUP: begin
                    // Address, chip select and data have settled for one clock.
                    write_pulse <= 1;
                    state <= WRITE_PULSE;
                end
                WRITE_PULSE: begin
                    write_pulse <= 0;
                    state <= WRITE_HOLD;
                end
                WRITE_HOLD: begin
                    // Keep the address and data valid after the write ends.
                    write_drive <= 0;
                    chip_enable <= 0;
                    state <= TURNAROUND;
                end
                TURNAROUND: begin
                    // The address is still zero and the FPGA bus is released.
                    chip_enable <= 1;
                    read_enable <= 1;
                    state <= READ_ACCESS;
                end
                READ_ACCESS: begin
                    // Sample after four clocks of SRAM read access.
                    clocks <= clocks + 1'b1;
                    if (&clocks) begin
                        first_expected <= PATTERN;
                        first_actual <= sram_data;
                        error_bits <= sram_data ^ PATTERN;
                        if (sram_data == PATTERN)
                            led <= ~led;
                        else begin
                            failed <= 1;
                            errors <= 1;
                        end
                        read_enable <= 0;
                        chip_enable <= 0;
                        state <= READ_RELEASE;
                    end
                end
                READ_RELEASE: begin
                    tested <= 1;
                    done <= 1;
                end
                default: state <= STARTUP;
            endcase
        end
    end
endmodule
