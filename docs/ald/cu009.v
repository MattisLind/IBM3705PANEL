// 3705-II Volume II, page 108. Bootstrap ROS selection.
module cu009 (
    input wire w2, w12, w22,
    output wire w205, w208
);
    wire w102 = ~(~w2 | w12);
    assign w205 = ~(w102 & ~w22);
    assign w208 = ~(~w102 & ~w22);
endmodule
