// Logical PH model for a sheet terminal labeled C with no input wedge.
// The extracted instances have no separately wired clear terminal.
module ald_polarity_hold #(parameter INITIAL_VALUE = 1'bx) (
    input wire control, data,
    output reg held
);
    // Optional simulation seed for free-running timing rings only.
    if (INITIAL_VALUE !== 1'bx) begin : seeded
        initial held = INITIAL_VALUE;
    end
    always @*
        if (control)
            held = data;
endmodule
