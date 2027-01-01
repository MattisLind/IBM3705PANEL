// IBM 3705-II Volume II, PDF page 52. Ports use sheet-local wire numbers.
module cd001 (
    input wire w2, w7, w12, w17, w22, w27, w32,
    input wire w37, w42, w47, w52, w57, w62, w67,
    input wire w72, w77, w82, w87,
    output wire w104, w117, w130, w132, w134, w144, w166,
    output wire w174, w176, w180, w185, w246, w249, w253,
    output wire w258, w264, w271, w278, w284, w305, w309,
    output wire w325, w339, w346, w349, w352, w357, w359,
    output wire w361, w363, w365, w367, w369, w371, w376,
    output wire w382, w388, w403, w409, w415, w421, w427
);
    wire w119, w125, w136, w142, w148, w202, w223, w227;

    // BD
    assign w104 = ~(~w17 & ~w27 & w87);

    // AK (DCD). Input weights in descending order.
    assign w117 = !({~w2, ~w47, ~w52, ~w57} == 4'd11);
    assign w119 = !({~w2, ~w47, ~w52, ~w57} == 4'd12);
    assign w125 = !({~w2, ~w47, ~w52, ~w57} == 4'd15);

    // FA (DCD). Input weights in descending order.
    assign w130 = !({~w2, ~w42, ~w62, ~w67} == 4'd8);
    assign w132 = !({~w2, ~w42, ~w62, ~w67} == 4'd9);
    assign w134 = !({~w2, ~w42, ~w62, ~w67} == 4'd10);
    assign w136 = !({~w2, ~w42, ~w62, ~w67} == 4'd11);
    assign w142 = !({~w2, ~w42, ~w62, ~w67} == 4'd14);
    assign w144 = !({~w2, ~w42, ~w62, ~w67} == 4'd15);

    // CG
    assign w148 = ~(~w7 & w67);

    // BH (DCD). Input weights in descending order.
    assign w166 = !({~w2, ~w47, ~w52, ~w57} == 4'd8);
    assign w174 = !({~w2, ~w47, ~w52, ~w57} == 4'd12);
    assign w176 = !({~w2, ~w47, ~w52, ~w57} == 4'd13);
    assign w180 = !({~w2, ~w47, ~w52, ~w57} == 4'd15);

    // BC
    assign w185 = ~w87;

    // CB
    assign w202 = ~w12 & ~w22 & ~w37 & ~w104;

    // AM
    assign w223 = ~w125 | (~w119 & ~w148);
    assign w227 = ~w223;

    // AE (DCD). Input weights in descending order.
    assign w246 = ({~w72, ~w117, ~w82, ~w142} == 4'd5);
    assign w249 = !({~w72, ~w117, ~w82, ~w142} == 4'd5);
    assign w253 = ({~w72, ~w117, ~w82, ~w142} == 4'd7);

    // CF
    assign w258 = ~w136;

    // CE
    assign w264 = ~w134;

    // BG
    assign w271 = ~w166;

    // BF
    // BF output wire 279 is numbered 278 at the sheet margin.
    wire w279 = ~w371;
    assign w278 = w279;

    // BE
    assign w284 = ~w82;

    // AC (DCD). Input weights in descending order.
    assign w305 = ({~w117, ~w72, w202, ~w142} == 4'd13);
    assign w309 = ({~w117, ~w72, w202, ~w142} == 4'd15);

    // CH
    assign w325 = ~(~w227 & (~w67 | w72 | w77));

    // CD
    assign w339 = w223 | w32;

    // CC (DCD). Input weights in descending order.
    assign w346 = ({~w77, ~w249} == 2'd1);
    assign w349 = ({~w77, ~w249} == 2'd3);
    assign w352 = !({~w77, ~w249} == 2'd3);

    // BB (DCD). Input weights in descending order.
    assign w357 = !({~w2, ~w72, ~w77, ~w82} == 4'd8);
    assign w359 = !({~w2, ~w72, ~w77, ~w82} == 4'd9);
    assign w361 = !({~w2, ~w72, ~w77, ~w82} == 4'd10);
    assign w363 = !({~w2, ~w72, ~w77, ~w82} == 4'd11);
    assign w365 = !({~w2, ~w72, ~w77, ~w82} == 4'd12);
    assign w367 = !({~w2, ~w72, ~w77, ~w82} == 4'd13);
    assign w369 = !({~w2, ~w72, ~w77, ~w82} == 4'd14);
    assign w371 = !({~w2, ~w72, ~w77, ~w82} == 4'd15);

    // BA
    assign w376 = ~w77;

    // AH
    assign w382 = ~w72;

    // CA
    assign w388 = ~w67;

    // AG
    assign w403 = ~w62;

    // AF
    assign w409 = ~w57;

    // AD
    assign w415 = ~w52;

    // AB
    assign w421 = ~w47;

    // AA
    assign w427 = ~w42;
endmodule
