// 3705-II Volume IIa, page 107. Scanner register occupancy and priority.
module cx002 (
    input wire w2, w8, w14, w20, w26, w32, w38, w44,
    input wire w50, w56, w62, w68, w74, w80, w86,
    output wire w204, w218, w225, w232, w239, w250, w257, w265,
    output wire w274, w283, w284
);
    wire w104, w125, w139, w153;
    wire gate_avail;
    ald_set_reset AD (~w2 & ~w44 & ~w68, w8 | (~w14 & ~w38), w104);
    ald_set_reset AC (~w2 & ~w44 & ~w62, w8 | (~w14 & ~w32), w125);
    ald_set_reset AB (~w2 & ~w44 & ~w56, w8 | (~w14 & ~w26), w139);
    ald_set_reset AA (~w2 & ~w44 & ~w50, w8 | (~w14 & ~w20), w153);
    ald_set_reset AE (w86, w80, gate_avail);
    wire w118 = ~gate_avail;
    assign w204 = ~(~w104 & ~w118);
    assign w218 = ~(~w125 & ~w118);
    assign w225 = ~(~w139 & ~w118);
    assign w232 = ~(~w153 & ~w118);
    assign w239 = ~(~w118 & ~^{w153, w139, w125, w104});
    assign w250 = ~w74 & w104;
    assign w257 = ~w74 & w125 & ~w104;
    assign w265 = ~w74 & w139 & ~w125 & ~w104;
    assign w274 = ~w74 & w153 & ~w139 & ~w125 & ~w104;
    assign w284 = w153 | w139 | w125 | w104;
    assign w283 = ~w284;
endmodule
