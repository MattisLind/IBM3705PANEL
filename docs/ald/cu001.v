// 3705-II Volume II, page 102. Panel indicators and sample pulses.
module cu001 (
    input wire w2, w9, w16, w23, w30, w37, w44, w51,
    input wire w58, w65, w72, w79, w86,
    output wire w116, w125, w159, w170, w204, w218, w230, w251,
    output wire w274, w281, w288, w304, w314
);
    wire w102 = ~w44 | ~w51;
    assign w116 = ~w65;
    assign w125 = ~w58;
    wire w137 = ~w2;
    wire w144 = ~w16;
    wire active;
    ald_set_reset AH (~w30 & w37, w72 | w79, active);
    assign w159 = ~active;
    assign w170 = w30 | ~w37;
    assign w204 = ~(~w102 & ~w116);
    assign w218 = ~(~w102 & ~w125);
    assign w230 = (~w125 & ~w137) | (~w116 & ~w144);
    assign w251 = (~w125 & ~w159) | (~w116 & ~w86);
    assign w274 = ~(~w51 & ~w116);
    assign w281 = ~(~w44 & ~w116);
    assign w288 = ~(~w51 & ~w125);
    assign w304 = ~(~w44 & ~w125);
    wire w309 = ~w9;
    wire w326 = ~w23;
    assign w314 = (~w309 & ~w125) | (~w326 & ~w116);
endmodule
