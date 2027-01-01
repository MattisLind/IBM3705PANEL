// 3705-II Volume II, PDF page 66. Machine check capture and error groups.
module ck006 (
    input wire w2, w7, w12, w17, w22, w27, w32, w37,
    input wire w42, w47, w52, w57, w62, w67, w72, w77,
    input wire w82, w87,
    output wire w103, w115, w125, w133, w203, w312, w321, w424,
    output wire w466, w503, w545, w571, w581
);
    wire w204, w303, w330, w339, w348, w357, w366, w375;
    wire w384, w402, w444, w457, w475, w484, w553, w562;
    // w204 inhibits further sets once a check has been recorded.
    // The FL outputs have wedges. Each member of captured is positive.
    wire [16:0] captured;
    ald_set_reset AE (~w2 & ~w204, w72, captured[0]);
    assign w103 = ~captured[0];
    ald_set_reset BD (~w57 & ~w204, w72, captured[1]);
    assign w303 = ~captured[1];
    ald_set_reset BC (~w7 & ~w204, w72, captured[2]);
    assign w312 = ~captured[2];
    ald_set_reset CA (~w67 & ~w204, w72, captured[3]);
    assign w321 = ~captured[3];
    ald_set_reset AA (~w47 & ~w204, w72, captured[4]);
    assign w330 = ~captured[4];
    ald_set_reset AB (~w12 & ~w204, w72, captured[5]);
    assign w339 = ~captured[5];
    ald_set_reset AC (~w77 & ~w204, w72, captured[6]);
    assign w348 = ~captured[6];
    ald_set_reset AF (~w52 & ~w204, w72, captured[7]);
    assign w357 = ~captured[7];
    ald_set_reset AH (~w82 & ~w204, w72, captured[8]);
    assign w366 = ~captured[8];
    ald_set_reset AG (~w17 & ~w204, w72, captured[9]);
    assign w375 = ~captured[9];
    ald_set_reset BA (~w27 & ~w204, w72, captured[10]);
    assign w384 = ~captured[10];
    ald_set_reset BB (~w22 & ~w204, w72, captured[11]);
    assign w457 = ~captured[11];
    ald_set_reset AD (~w62 & ~w204, w72, captured[12]);
    assign w466 = ~captured[12];
    ald_set_reset BE (~w32 & ~w204, w72, captured[13]);
    assign w475 = ~captured[13];
    ald_set_reset BF (~w87 & ~w204, w72, captured[14]);
    assign w484 = ~captured[14];
    ald_set_reset BG (~w42 & ~w204, w72, captured[15]);
    assign w553 = ~captured[15];
    ald_set_reset BH (~w37 & ~w204, w72, captured[16]);
    assign w562 = ~captured[16];

    assign w115 = ~(~w384 | ~w553); // GK
    assign w125 = ~(~w339 | ~w375 | ~w475); // CF
    assign w133 = ~(~w348 | ~w366 | ~w484); // CC
    assign w204 = ~w466 | ~w103 | ~w312 | ~w321 | ~w424 | ~w545 | ~w503; // CE
    assign w203 = ~w204; // CE
    assign w402 = ~w303 | ~w475; // FH
    assign w424 = ~(~w330 | ~w339 | ~w348); // CB
    assign w444 = ~w357 | ~w366; // FD
    assign w503 = ~(w402 | ~w484 | ~w553 | ~w562); // CG
    assign w545 = ~(w444 | ~w375 | ~w384 | ~w457); // CD
    assign w571 = ~(~w103 | ~w312 | ~w321); // CH
    assign w581 = ~(~w457 | ~w562); // GL
endmodule
