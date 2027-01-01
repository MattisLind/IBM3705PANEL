// 3705-II Volume IIa, page 120. Zero latches by program level.
module cz004 (
    input wire w2, w9, w16, w23, w30, w37, w44, w51, w58, w65, w72, w79, w86,
    output wire w204, w210, w438
);
    wire set_z = ~w2 & ~w65 & ~w79;
    wire clear_z = ~w2 & ~w72 & ~w79;
    wire z1, z2, z3, z4, z5;
    ald_set_reset AA (~w9 & set_z, ~w9 & clear_z, z1);
    ald_set_reset AB (~w16 & set_z, ~w16 & clear_z, z2);
    ald_set_reset AC (~w23 & set_z, ~w23 & clear_z, z3);
    ald_set_reset AD (~w30 & set_z, ~w30 & clear_z, z4);
    ald_set_reset AE ((~w37 & set_z) | (~w44 & ~w58 & ~w86),
                      (~w37 & clear_z) | (~w44 & ~w58 & w86), z5);
    assign w204 = ~w51 & z5;
    assign w210 = ~((~w9 & z1) | (~w16 & z2) | (~w23 & z3) |
                    (~w30 & z4) | (~w37 & z5));
    assign w438 = 1'b1;
endmodule
