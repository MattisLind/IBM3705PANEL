// Functional pin budget for ISE. Leave simulation probes internal.
module controller #(parameter integer STORAGE_KIB=256)(
 input scanner_run, timer_tick, bypass_ccu_check, output hard_stop,
 input clk, load, csb1_present,
 input line20_dcd, line20_dsr, output line20_dtr,
 input line20_rx, line20_rx_tick, line20_cts, line20_bit_tick, output line20_rts, line20_tx, line20_tx_valid,
 input line23_dcd, line23_dsr, line23_cts, line23_bit_tick, b_rx, b_tick,
 output b_rts, b_valid, b_tx, output line23_dtr, line23_new_sync, output [4:0] line23_clock_mode,
 input cmd_valid, input [7:0] cmd, input [15:0] count, output cmd_ready,
 input data_valid, input [7:0] data, output data_ready,
 output response_data, response_tag, output response_valid, output [7:0] response, input response_ready,
 output req, output [17:0] addr, output [1:0] be, output [15:0] wd,
 input ack, input [15:0] rd, output fault, error
);
 ipl #(.STORAGE_KIB(STORAGE_KIB)) core(
   .line20_dcd(line20_dcd),.line20_dsr(line20_dsr),.line20_dtr(line20_dtr),
   .line20_rx(line20_rx),.line20_rx_tick(line20_rx_tick),
   .line20_cts(line20_cts),.line20_bit_tick(line20_bit_tick),
   .line20_rts(line20_rts),.line20_tx(line20_tx),.line20_tx_valid(line20_tx_valid),
   .line23_cts(line23_cts),.line23_bit_tick(line23_bit_tick),
   .b_rx(b_rx),.b_tick(b_tick),.b_rts(b_rts),.b_valid(b_valid),.b_tx(b_tx),
   .line23_dcd(line23_dcd),.line23_dsr(line23_dsr),.line23_dtr(line23_dtr),
   .line23_clock_mode(line23_clock_mode),.line23_new_sync(line23_new_sync),
   .scanner_run(scanner_run),.csb1_present(csb1_present),.timer_tick(timer_tick),.bypass_ccu_check(bypass_ccu_check),.hard_stop(hard_stop),.clk(clk),.load(load),.cmd_valid(cmd_valid),.cmd(cmd),.count(count),
   .cmd_ready(cmd_ready),.data_valid(data_valid),.data(data),.data_ready(data_ready),
   .response_data(response_data),.response_tag(response_tag),.response_valid(response_valid),.response(response),.response_ready(response_ready),
   .req(req),.addr(addr),.be(be),.wd(wd),.ack(ack),.rd(rd),.inspect(3'b0),
   // Simulation and diagnostic probes stay internal to this pin budget.
   .gr(),.retire(),.pc(),.ir(),.level(),.carry(),.zero(),.fetching(),
   .irq(),.pointer(),.residual(),.incwar(),.io_in(),.control(),.flags(),
   .command_reg(),.data_buffer(),.steal(),.io_req(),.io_write(),.port_no(),.io_out(),
   .fault(fault),.error(error));
endmodule
