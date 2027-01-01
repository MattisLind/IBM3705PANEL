// IBM 3705-II Volume II, PDF page 53. Ports use sheet-local wire numbers.
module cd002 (
    input wire w2, w6, w10, w14, w18, w22, w26,
    input wire w30, w34, w38, w42, w46, w50, w54,
    input wire w58, w62, w66, w70, w74, w78, w82,
    input wire w86, w90,
    output wire w103, w112, w121, w131, w141, w149, w150,
    output wire w156, w163, w164, w171, w181, w182, w187,
    output wire w188, w203, w232, w304
);
    wire w113, w122, w204;

    // AA
    assign w103 = ~w14 & ~w22 & ~w70 & ~w78 & ~w86;

    // AB
    assign w113 = ~w14 & ~w18 & ~w70 & ~w82 & ~w86;
    assign w112 = ~w113;

    // BB
    assign w122 = (~w26 & ~w38) | (~w70 & ~w74 & ~w86);
    assign w121 = ~w122;

    // AC
    assign w131 = ~(~w14 & ~w18 & ~w22 & ~w70 & ~w86);

    // AH
    assign w141 = ~(w46 | w50 | w54 | w58);

    // AF
    assign w149 = ~w26 & ~w38;
    assign w150 = ~w149;

    // BF
    assign w156 = ~w62 & ~w66;

    // AG
    assign w163 = ~w34 & ~w42 & ~w90;
    assign w164 = ~w163;

    // BC
    assign w171 = ~((~w30 & ~w70) | (~w34 & ~w42 & ~w90));

    // AE
    assign w181 = ~w30 & ~w70;
    assign w182 = ~w181;

    // AD
    assign w187 = ~w70 & ~w74 & ~w86;
    assign w188 = ~w187;

    // BA
    assign w204 = w103 | w113 | (~w14 & ~w18 & ~w22 & ~w70 & ~w86);
    assign w203 = ~w204;

    // BD
    assign w232 = ~w2 & ~w6 & ~w10 & ~w141;

    // BE
    assign w304 = ~(w204 | w122);
endmodule
