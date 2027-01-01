// 3705-II Volume III, page 28. This sheet uses signal names without wire numbers.
module dh011 (
    input wire [4:2] z_reg_n, ccu_indata, adbus, inbus,
    input wire set_tar, set_sar, gate_ccu_n, gate_adbus_n, gate_inbus_n, gate_tar_n,
    output wire [4:2] tar_n, y_bus_n, sar, sar_n
);
    assign y_bus_n = ~(({3{gate_ccu_n}} | ccu_indata) &
                       ({3{gate_adbus_n}} | adbus) &
                       ({3{gate_inbus_n}} | inbus) &
                       ({3{gate_tar_n}} | ~tar_n));
    assign sar_n = ~sar;
    genvar i;
    for (i = 2; i <= 4; i = i + 1) begin : bit_slice
        ald_polarity_hold tar_hold (set_tar, z_reg_n[i], tar_n[i]);
        ald_polarity_hold sar_hold (set_sar, ~y_bus_n[i], sar[i]);
    end
endmodule
