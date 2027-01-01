// 3705-II ALD AP005, Volume II, PDF page 28.
// Function select rotor and gated input bits
module ap005 (
    input wire w2,
    input wire [20:7] contact,
    output wire w104, w118, w132, w146, w160, w174, w488,
    output wire w553, w567, w581
);
    // -Gate input 72 qualifies the six A OR sections.
    assign {w104, w118, w132} = {3{~w2}} & {contact[14], contact[12], contact[11]};
    assign {w146, w160, w174} = {3{~w2}} & {contact[10], contact[9], contact[7]};
    assign w488 = ~contact[16]; // TAR and OP reg
    assign w553 = ~contact[19]; // storage address
    assign w567 = ~contact[17]; // status
    assign w581 = ~contact[20]; // register address
endmodule
