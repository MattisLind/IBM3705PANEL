// IBM 3705-II Volume II, PDF page 54. Ports use sheet-local wire numbers.
module cd003 (
    input wire w2, w5, w8, w11, w14, w17, w20,
    input wire w23, w26, w29, w32, w35, w38, w41,
    input wire w44, w47, w50, w53, w56, w59, w62,
    input wire w65, w68, w71,
    output wire w117, w125, w126, w135, w202, w214, w233,
    output wire w237, w240, w245, w246, w258, w271, w272,
    output wire w280, w281, w288, w289, w303, w373, w382,
    output wire w403, w439, w453, w461, w464, w467, w470,
    output wire w476, w483, w484, w504, w505, w511, w519,
    output wire w527, w533, w539, w545, w551
);
    wire w102, w109, w186;

    // BE
    assign w102 = ~(~w32 & ~w68 & w71);

    // BF
    assign w109 = ~(~w35 & ~w68 & w71);

    // BC
    assign w117 = ~w8 & ~w50;

    // AA
    assign w125 = ~w14 & ~w23 & ~w32 & ~w59 & w62;
    assign w126 = ~w125;

    // AH
    assign w135 = ~(~w17 & ~w26);

    // DE
    assign w186 = ~(~w8 & ~w11 & ~w20 & ~w65 & w71);

    // AF
    assign w202 = (~w32 & ~w71) | (~w102 & ~w47);

    // AG
    assign w214 = (~w71 & ~w35) | (~w47 & ~w109);

    // BG (DCD). Input weights in descending order.
    assign w233 = ({~w135, ~w23, ~w62, ~w53, ~w32} == 5'd11);
    assign w237 = ({~w135, ~w23, ~w62, ~w53, ~w32} == 5'd27);
    assign w240 = !({~w135, ~w23, ~w62, ~w53, ~w32} == 5'd27);

    // CC
    assign w246 = (w47 & ~w102) | (w47 & ~w109);
    assign w245 = ~w246;

    // BK
    assign w258 = ~w102 | ~w109;

    // AD
    assign w271 = w47 & ~w102;
    assign w272 = ~w271;

    // AE
    assign w280 = w47 & ~w109;
    assign w281 = ~w280;

    // CD
    assign w288 = ~w44 & ~w186;
    assign w289 = ~w288;

    // BD
    assign w303 = w202 | w214;

    // DD
    assign w373 = ~(w214 | (w47 & ~w109));

    // DF
    assign w382 = ~w2 & ~w5 & ~w44 & ~w186;

    // DB
    assign w403 = ~(w29 | w237 | w125 | w117 | w303);

    // CH
    assign w439 = ~(w117 | w303 | w246);

    // CG
    assign w453 = w125 | w117 | w303;

    // DA (DCD). Input weights in descending order.
    assign w461 = ({~w289, ~w62} == 2'd2);
    assign w464 = !({~w289, ~w62} == 2'd2);
    assign w467 = ({~w289, ~w62} == 2'd3);
    assign w470 = !({~w289, ~w62} == 2'd3);

    // CF
    assign w476 = ~(~w23 & ~w35);

    // CE
    assign w483 = ~w476 & (~w47 | w62 | w476);
    assign w484 = ~w483;

    // BM
    assign w504 = w47 & ~w62 & ~w476;
    assign w505 = ~w504;

    // CB
    assign w511 = ~(w41 | (~w56 & ~w126));

    // CA
    assign w519 = ~(w38 | (~w17 & ~w126));

    // BB
    assign w527 = ~w56 & ~w126;

    // BA
    assign w533 = ~w17 & ~w126;

    // DC
    assign w539 = ~w71;

    // AC
    assign w545 = ~w65;

    // AB
    assign w551 = ~w62;
endmodule
