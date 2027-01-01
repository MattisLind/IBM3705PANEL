// Simulation bridge. The CCU supplies copy addresses, byte strobes and execution.
// CW001 through CU012 supplies the actual storage write data during IPL.
module ald_ipl (
    input wire clk, por, test_reset, load_button, reset_button, sample_a, sample_b,
    output wire load_lamp, panel_lamp, hard_stop_lamp, test_lamp, wait_lamp,
    output wire [0:3] display_b,
    output wire reset, ipl1, ipl2, bootstrap, loaded, countdown_n,
    output wire req, output wire [17:0] addr, output wire [1:0] be,
    output wire [15:0] wd, input wire ack, input wire [15:0] rd,
    output wire retire, output wire [17:0] pc, output wire [15:0] ir,
    output wire fault, error, hard_stop, cmd_ready,
    input wire cmd_valid, input wire [7:0] cmd, input wire [15:0] count,
    input wire data_valid, input wire [7:0] data, output wire data_ready,
    output wire response_valid, output wire [7:0] response, input wire response_ready
);
    wire [7:0] byte_data;
    wire core_req, fetching;
    wire [15:0] op, sense;
    wire [15:0] core_wd;
    reg copy_complete;
    // Keep the CCU in LOAD through the panel countdown. Hold the first fetch
    // until the SAR carry has cleared CU010's IPL 1 latch at T2.
    wire hold_load = por | reset | ~ipl2;
    assign req = core_req & ~hold_load & ~(ipl1 & copy_complete);
    wire accepted = req & ack;
    always @(posedge clk)
        if (hold_load) copy_complete <= 0;
        else if (bootstrap && accepted && addr == 18'h1fe && be == 2'b01)
            copy_complete <= 1;

    // CW001 uses IBM SAR 0.7 as byte select and 1.0..1.7 as word index.
    wire [17:0] core_addr;
    wire [1:0] core_be;
    wire [17:1] frame_address;
    wire [17:0] sar;
    wire [17:0] adbus = copy_complete && ipl1 ? 18'h200 :
                        bootstrap ? {9'b0, core_be[0], core_addr[8:1]} : core_addr;
    assign addr = bootstrap ? {9'b0,frame_address[7:1],sar[0],1'b0} :
                              {frame_address,sar[0]};
    assign be = bootstrap ? (frame_address[8] ? 2'b01 : 2'b10) : core_be;
    ald_backplane backplane (
        .osc_8mhz(clk), .power_reset(por), .test_reset(test_reset),
        .load_button(load_button), .reset_button(reset_button),
        .sample_a(sample_a), .sample_b(sample_b), .set_sar(1'b1),
        .gate_indata_n(~bootstrap), .adapter_address(adbus), .channel_ipl(1'b0),
        .frame_address(frame_address), .sar(sar), .ros_byte(byte_data),
        .load_lamp(load_lamp), .panel_lamp(panel_lamp), .hard_stop_lamp(hard_stop_lamp),
        .test_lamp(test_lamp), .wait_lamp(wait_lamp), .display_b(display_b),
        .reset(reset), .ipl1(ipl1), .ipl2(ipl2), .bootstrap(bootstrap),
        .store_data(bootstrap ? {byte_data, byte_data} : core_wd),
        .memory_data(rd), .write_data(wd), .set_op(fetching & accepted),
        .sense(sense), .op(op), .loaded(loaded), .countdown_n(countdown_n));

    ipl core (
        .clk(clk), .load(hold_load), .csb1_present(1'b1), .scanner_run(1'b0),
        .timer_tick(1'b0), .bypass_ccu_check(1'b0), .inspect(3'b0),
        .line20_dcd(1'b0), .line20_dsr(1'b0), .line20_rx(1'b1),
        .line20_rx_tick(1'b0), .line20_cts(1'b0), .line20_bit_tick(1'b0),
        .line23_dcd(1'b0), .line23_dsr(1'b0), .line23_cts(1'b0),
        .line23_bit_tick(1'b0), .b_rx(1'b1), .b_tick(1'b0),
        .cmd_valid(cmd_valid), .cmd(cmd), .count(count), .cmd_ready(cmd_ready),
        .data_valid(data_valid), .data(data), .data_ready(data_ready),
        .response_valid(response_valid), .response(response), .response_ready(response_ready),
        .req(core_req), .addr(core_addr), .be(core_be), .wd(core_wd), .ack(accepted),
        .fetching(fetching), .rd(fetching ? op : sense),
        .retire(retire), .pc(pc), .ir(ir), .fault(fault), .error(error), .hard_stop(hard_stop));
endmodule
