// Repeating write/read waveform for the LI-XS6V20 SRAM.
module sram_scope #(
    parameter ADDRESS_BITS = 18
) (
    input clk,
    output [ADDRESS_BITS-1:0] sram_addr,
    inout [15:0] sram_data,
    output reg sram_ce_n = 1, sram_oe_n = 1, sram_we_n = 1,
    output sram_lb_n, sram_ub_n,
    output reg trigger = 0, match_pulse = 0, mismatch_pulse = 0
);
    localparam STARTUP = 0, TRIGGER = 1, WRITE_SETUP = 2,
               WRITE_SELECT = 3, WRITE_START = 4, WRITE_ACCESS = 5,
               WRITE_DESELECT = 6, WRITE_RELEASE = 7, TURNAROUND = 8,
               READ_SETUP = 9, READ_SELECT = 10, READ_START = 11,
               READ_ACCESS = 12, READ_DESELECT = 13, READ_RELEASE = 14,
               RESULT = 15, ADVANCE = 16;

    reg [4:0] state = STARTUP;
    reg [15:0] startup_count = 0;
    reg access_count = 0;
    reg [31:0] mismatch_count = 0, checked_count = 0;
    reg [ADDRESS_BITS-1:0] step = 0;
    reg primed = 0;
    // Reverse the upper half so opposite half-sweeps visit complementary words.
    wire upper = step[ADDRESS_BITS-1];
    wire [ADDRESS_BITS-1:0] address =
        {upper, step[ADDRESS_BITS-2:0] ^ {(ADDRESS_BITS-1){upper}}};
    wire [ADDRESS_BITS-1:0] read_address = ~address;
    wire [15:0] pattern = address[15:0];
    reg address_enable = 0, data_enable = 0;
    reg matched = 0;

    assign sram_lb_n = 0;
    assign sram_ub_n = 0;
    assign sram_addr = address_enable ? (data_enable ? address : read_address) : {ADDRESS_BITS{1'bz}};
    assign sram_data = data_enable ? pattern : 16'bz;

    // At 50 MHz, each state transition is separated by 20 ns.
    // Access states hold WE or OE low for two clocks (40 ns).
    always @(posedge clk) begin
        case (state)
            STARTUP: begin
                startup_count <= startup_count + 1'b1;
                if (&startup_count)
                    state <= TRIGGER;
            end
            TRIGGER: begin
                trigger <= 1;
                state <= WRITE_SETUP;
            end
            WRITE_SETUP: begin
                trigger <= 0;
                address_enable <= 1;
                data_enable <= 1;
                state <= WRITE_SELECT;
            end
            WRITE_SELECT: begin
                sram_ce_n <= 0;
                state <= WRITE_START;
            end
            WRITE_START: begin
                sram_we_n <= 0;
                access_count <= 0;
                state <= WRITE_ACCESS;
            end
            WRITE_ACCESS: begin
                access_count <= 1;
                if (access_count) begin
                    sram_we_n <= 1;
                    state <= WRITE_DESELECT;
                end
            end
            WRITE_DESELECT: begin
                sram_ce_n <= 1;
                state <= WRITE_RELEASE;
            end
            WRITE_RELEASE: begin
                address_enable <= 0;
                data_enable <= 0;
                state <= TURNAROUND;
            end
            TURNAROUND: state <= READ_SETUP;
            READ_SETUP: begin
                address_enable <= 1;
                state <= READ_SELECT;
            end
            READ_SELECT: begin
                sram_ce_n <= 0;
                state <= READ_START;
            end
            READ_START: begin
                sram_oe_n <= 0;
                access_count <= 0;
                state <= READ_ACCESS;
            end
            READ_ACCESS: begin
                access_count <= 1;
                if (access_count) begin
                    matched <= sram_data == read_address[15:0];
                    sram_oe_n <= 1;
                    state <= READ_DESELECT;
                end
            end
            READ_DESELECT: begin
                sram_ce_n <= 1;
                state <= READ_RELEASE;
            end
            READ_RELEASE: begin
                address_enable <= 0;
                state <= RESULT;
            end
            RESULT: begin
                match_pulse <= primed && matched;
                mismatch_pulse <= primed && !matched;
                if (primed) begin
                    checked_count <= checked_count + 1'b1;
                    if (!matched)
                        mismatch_count <= mismatch_count + 1'b1;
                end
                state <= ADVANCE;
            end
            ADVANCE: begin
                match_pulse <= 0;
                mismatch_pulse <= 0;
                if (&step[ADDRESS_BITS-2:0])
                    primed <= 1;
                step <= step + 1'b1;
                state <= TRIGGER;
            end
            default: state <= STARTUP;
        endcase
    end

    // Register Gray codes before crossing into the independently clocked TAP.
    // Each counter changes by at most one per transaction.
    reg [63:0] gray = 0;
    always @(posedge clk)
        gray <= {checked_count ^ (checked_count >> 1),
                 mismatch_count ^ (mismatch_count >> 1)};

    wire tck_raw, tck, capture, shift, selected, tdi;
    (* ASYNC_REG = "TRUE" *) reg [63:0] meta = 0, synced = 0;
    reg [79:0] scan = 0;
    BSCAN_SPARTAN6 #(.JTAG_CHAIN(1)) user1 (
        .TCK(tck_raw), .CAPTURE(capture), .SHIFT(shift), .SEL(selected),
        .TDI(tdi), .TDO(scan[0]), .DRCK(), .RESET(), .RUNTEST(), .TMS(), .UPDATE()
    );
    BUFG jtag_clock (.I(tck_raw), .O(tck));
    always @(posedge tck) begin
        meta <= gray;
        synced <= meta;
        if (selected && capture)
            scan <= {16'h3705, synced};
        else if (selected && shift)
            scan <= {tdi, scan[79:1]};
    end
endmodule
