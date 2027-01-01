// 3705-II Volume II, page 85. I/O register selection 70–77.
module cq004 (
    input wire w2, w11, w20, w29, w38, w47, w56, w65, w74, w83,
    output wire w104, w117, w125, w133, w141, w149, w203, w210
);
    wire read_group = ~w56 & ~w74 & ~w83;
    assign w104 = ~(~w56 & ~w65 & ~w83);
    assign w117 = ~(~w20 & read_group);
    assign w125 = ~w11 & read_group;
    assign w133 = ~(~w47 & read_group);
    assign w141 = ~w38 & read_group;
    assign w149 = ~(~w29 & read_group);
    assign w203 = ~(~w2 & ~w104);
    assign w210 = ~w38 & ~w104;
endmodule
