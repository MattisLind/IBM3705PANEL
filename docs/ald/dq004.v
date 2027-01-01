// 3705-II Volume III, page 84. OP register drivers.
module dq004 (
    input wire w2, w12, w22, w32, w42,
    output wire w103, w110, w117, w124, w131
);
    assign w103 = ~w42;
    assign w110 = ~w32;
    assign w117 = ~w22;
    assign w124 = ~w12;
    assign w131 = ~w2;
endmodule
