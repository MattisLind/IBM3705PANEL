// 3705-II Volume II, page 104. Address compare and program stop.
module cu004 (
    input wire w2, w6, w10, w14, w18, w22, w26, w30,
    input wire w34, w38, w42, w46, w50, w54, w58, w62,
    input wire w66, w70, w74, w78, w82, w86,
    output wire w305, w332, w406, w425, w504
);
    wire w103 = ~((~w14 & ~w34) | (~w14 & ~w42 & ~w50) | (w14 & ~w42 & ~w46));
    wire w116 = ~(w10 | w78);
    wire w122 = ~w26 & ~w66;
    wire w203 = ~w22 & ~w38 & ~w54 & ~w86 & ~w103;
    wire w212 = ~(w74 | (~w54 & ~w116));
    wire w303;
    ald_set_reset AH ((w6 & w203) | (~w30 & ~w70) | (~w18 & ~w212), w82 | w122, w303);
    assign w305 = ~w303;
    assign w332 = ~(w2 & w203);
    ald_set_reset AF (w203, w82 | w122 | (~w18 & ~w38 & ~w303), w406);
    wire w404 = ~w406;
    assign w425 = ~w58 & ~w305;
    assign w504 = ~w62 & ~w404;
endmodule
