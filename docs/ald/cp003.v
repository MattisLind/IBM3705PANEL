// 3705-II Volume II, page 78. Current and entered program levels.
module cp003 (
    input wire w2, w8, w14, w20, w26, w32, w38, w44, w50, w56, w62, w68, w74, w80,
    output wire w139, w140, w204, w206, w303, w403, w404, w415, w416, w428,
    output wire w439, w440, w504, w506, w519, w521, w534, w536, w548
);
    wire w102 = ~(~w2 & ~w32 & ~w38 & ~w74);
    assign w139 = ~w20 & ~w26 & ~w68;
    assign w140 = ~w139;
    assign w303 = ~((~w44 & ~w204) | (~w50 & ~w519) |
                    (~w56 & ~w534) | (~w62 & ~w504));
    wire sample = (~w14 & ~w68) | (~w8 & ~w303);
    wire w427;
    ald_polarity_hold AD (sample, ~w44, w415);
    ald_polarity_hold level2 (sample, ~w50, w427);
    ald_polarity_hold level3 (sample, ~w56, w439);
    ald_polarity_hold level4 (sample, ~w62, w403);
    assign w416 = ~w415;
    assign w428 = ~w427;
    assign w440 = ~w439;
    assign w404 = ~w403;
    assign w548 = w415 | w427 | w439 | w403;

    ald_set_reset BA (~w102 & ~w416, w80 | (w139 & ~w416), w204);
    ald_set_reset BB (~w102 & ~w428, w80 | (w139 & ~w428), w519);
    ald_set_reset BC (~w102 & ~w440, w80 | (w139 & ~w440), w534);
    ald_set_reset BD (~w102 & ~w404, w80 | (w139 & ~w404), w504);
    assign w206 = ~w204;
    assign w521 = ~w519;
    assign w536 = ~w534;
    assign w506 = ~w504;
endmodule
