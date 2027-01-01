// 3705-II Volume II, page 73. Memory control.
module cm001 (
    input wire w2, w12, w22, w32, w42, w52, w62, w72, w82,
    output wire w203, w304, w310
);
    wire w103 = ~w22 & ~w42 & ~w82; // AB
    ald_set_reset AA (~w2 & ~w32, w103, w203);
    wire w205 = ~w203;
    // AA's R exit 205 enables calls outside D.T0–T1. IBM MLM 7-250
    // shows both A and C calls and MEM STORE NEW outside MEM RESET.
    assign w304 = ~(~w52 & w205); // AD
    assign w310 = ~w12 & ~w62 & ~w72 & w205; // AC
endmodule
