// Functional model of an ALD FL block with decoded active-high S and R.
// No power-up value is assumed. Simultaneous set and reset are ambiguous.
module ald_set_reset (
    input wire set, reset,
    output reg held
);
    always @*
        case ({set, reset})
            2'b00: ;
            2'b10: held = 1'b1;
            2'b01: held = 1'b0;
            default: held = 1'bx;
        endcase
endmodule
