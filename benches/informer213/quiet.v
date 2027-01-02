// JTAG-only loopback. BitGen must set UnusedPin:Pullnone.
module quiet;
    wire tdi;
    BSCAN_SPARTAN6 #(.JTAG_CHAIN(1)) user1 (.TDI(tdi), .TDO(tdi));
endmodule
