// 3705-II Volume II, page 90. Installed options and ROS escape.
module cr004 (
    input wire w2, w12, w22, w32,
    output wire w103, w111, w118
);
    assign w103 = ~w32;
    assign w111 = ~w2 & ~w22;
    assign w118 = ~w12 & ~w22;
endmodule
