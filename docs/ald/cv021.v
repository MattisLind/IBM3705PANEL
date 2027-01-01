// 3705-II Volume II, page 117. Store key buffers 0 and 1.
module cv021 (
    input wire w2, w10, w18, w26, w34, w42, w50, w58, w66, w74, w82,
    output wire w213, w218, w223, w239, w244, w249
);
    ald_store_keys keys (~{w2, w10, w18, w26, w34}, {w58, w66, w74},
                         w82, w42, w50, {w239, w244, w249}, {w213, w218, w223});
endmodule
