// 3705-II Volume IIa, page 121. Carry latches by program level.
module cz005 (
    input wire w2, w8, w14, w20, w26, w32, w38, w44, w50, w56, w62, w68, w74, w80,
    output wire w204, w210
);
    wire set_c = ~w2 & ~w56 & ~w62;
    wire clear_c = ~w2 & ~w56 & ~w68;
    wire c1, c2, c3, c4, c5;
    ald_set_reset AB (~w8 & set_c, ~w8 & clear_c, c1);
    ald_set_reset AC (~w14 & set_c, ~w14 & clear_c, c2);
    ald_set_reset AA (~w20 & set_c, ~w20 & clear_c, c3);
    ald_set_reset AD (~w26 & set_c, ~w26 & clear_c, c4);
    ald_set_reset AE (~w74 | (~w32 & set_c) | (~w38 & ~w50 & ~w80),
                      (~w32 & clear_c) | (~w38 & ~w50 & w80), c5);
    assign w204 = ~w44 & c5;
    assign w210 = ~((~w8 & c1) | (~w14 & c2) | (~w20 & c3) |
                    (~w26 & c4) | (~w32 & c5));
endmodule
