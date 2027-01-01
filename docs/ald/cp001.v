// 3705-II Volume II, page 76. Cycle steal priority.
module cp001 (
    input wire w2, w8, w14, w20, w26, w32, w38, w44,
    input wire w50, w56, w62, w68, w74, w80,
    output wire w510, w546, w547, w553, w554, w563, w564, w570, w582
);
    wire w103 = ~w20 & ~w32;
    wire w138 = ~w26 & ~w38;
    wire w173 = ~w50 & w56;
    wire w204, w215, w226, w233, w240;
    ald_polarity_hold AB (w103, ~w62, w204);
    ald_polarity_hold AC (w103, ~(w50 & ~w74 & ~w80), w215);
    ald_polarity_hold AD (w103, ~w14, w226);
    ald_polarity_hold AE (w103, ~w2, w233);
    ald_polarity_hold AF (w103, ~w8, w240);

    wire w302 = ~w204 | w215;
    wire w403 = ~w226 & ~w302;
    wire w404 = ~w403;
    wire w503 = w302 | w403;
    wire w109 = ~w233 & ~w503;
    wire w210 = w109 | w503;
    wire w308 = ~w240 & ~w210;
    wire w309 = ~w308;
    wire w409 = w308 | w210;
    wire w365 = ~w44 & ~w204 & ~w173;
    wire w366 = ~w365;
    wire w479 = ~(w215 | (~w204 & ~w365));
    wire w467;
    ald_polarity_hold CA (w138, ~w366, w467);
    ald_polarity_hold CB (w138, ~w479, w582);
    ald_polarity_hold CD (w138, ~w404, w564);
    ald_polarity_hold CE (w138, ~w409, w510);
    ald_polarity_hold CF (w138, w109, w554);
    ald_polarity_hold CG (w138, ~w309, w547);
    assign w546 = ~w547;
    assign w553 = ~w554;
    assign w563 = ~w564;
    assign w570 = ~w68 & (w68 | w467); // CH
endmodule
