// IBM 3705-II Volume II, PDF page 71. Local-store E2 and zone selection.
module cl004 (
    input wire w2, w6, w10, w14, w18, w22, w26, w30, w34,
    input wire w38, w42, w46, w50, w54, w58, w62, w66, w70, w74,
    output wire w260, w267, w274, w449, w456, w504, w532
);
    wire w102, w109, w113, w122, w124, w137, w202;
    wire w303, w304, w324, w325, w331, w332, w403, w424, w435;
    wire level3, level4, level5;

    assign w102 = ~w14;                    // BH
    assign w109 = ~w54 | (~w50 & ~w22);  // BM, A-OR with complementary outputs
    assign w113 = ~w109;
    assign w122 = ~(w62 & ~w58);           // DD, decode 2
    assign w124 = ~(~w62 & ~w58);          // DD, decode 3
    assign w137 = ~(~w26 & ~w62);          // AB
    assign w202 = (~w6 & ~w10) | (~w2 & ~w102 & ~w10); // BA

    assign w260 = ~w113 & ~w74;            // BG
    assign w267 = ~w113 & ~w70;            // BF
    assign w274 = ~w113 & ~w66;            // BE

    ald_polarity_hold AC (w202, ~w42, level4);
    ald_polarity_hold AE (w202, ~w46, level5);
    ald_polarity_hold AA (w202, ~w38, level3);
    assign {w303, w304} = {level4, ~level4};
    assign {w324, w325} = {level5, ~level5};
    assign {w331, w332} = {level3, ~level3};

    // AF and AG use a 3AO block as a 2AO, with the tie-up as drawn.
    assign w403 = (~w30 & ~w34) | (~w109 & ~w304) | (~w113 & ~w122);
    assign w424 = (~w18 & ~w30) | (~w109 & ~w325) | (~w113 & ~w124);
    assign w435 = (~w109 & ~w332) | (~w137 & ~w113); // DF
    assign w449 = ~(w331 | w324);         // BD
    assign w456 = ~(w303 | w324);         // BC
    assign w504 = ~(w403 | w424);         // BB
    assign w532 = ~(w435 | w424);         // AH
endmodule
