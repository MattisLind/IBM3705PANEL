// 3705-II ALD CA004, Volume II page 43, part 1750146.
// Electrical levels at A-B3J2. See ca004.md for the faded AG input.
module ca004 (
    input wire w2, w8, w14, w20, w26, w32, w38, w44,
    input wire w50, w56, w62, w68, w74, w80, w86,
    output wire w122, w134, w146, w157, w171, w184,
    output wire w210, w211, w218, w225, w235, w304
);
    // AB, AC and AD. The interconnects are low-true.
    wire w102 = ~(w2 | w8  | w38 | w44 | w56 | w62);
    wire w111 = ~(w2 | w14 | w38 | w50 | w56 | w62);
    wire w202 = ~(w80 | ~w102 | ~w111);

    // BF, AR above A feeding OR. Only the A inputs have wedges.
    assign w304 = ~(w74 | (~w62 & ~w202));

    // OR controls, bytes 1, 0 and X. AG's first input is inferred.
    ald_polarity_hold BA (w86, w2 | w14 | w62 | w80, w122);
    ald_polarity_hold AH (w86, w2 | w8  | w62 | w80, w134);
    ald_polarity_hold AG (w86, w2       | w62 | w80, w146);

    // AND controls. AF and AE repeat the AB/AC terms on separate gates.
    ald_polarity_hold AF (w86, w2 | w14 | w38 | w50 | w56 | w62, w157);
    ald_polarity_hold AE (w86, w2 | w8  | w38 | w44 | w56 | w62, w171);
    ald_polarity_hold AA (w86, w2 | w38 | w62, w184);

    // Subtract A and ADD controls for X, 1 and 0.
    ald_polarity_hold BE (w86, ~w68, w211);
    assign w210 = ~w211;
    ald_polarity_hold BB (w86, ~w26, w218);
    ald_polarity_hold BD (w86, w20 | w32, w225);
    ald_polarity_hold BC (w86, w20 | w32, w235);
endmodule
