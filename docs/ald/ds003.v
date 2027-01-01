// 3705-II Volume III, page 91. Storage connectors.
module ds003 (
    input wire w2, w7, w12, w17, w22, w27, w32, w37, w42, w47,
    input wire w52, w57, w62, w67, w72, w77, w82, w87,
    output wire w101, w102, w104, w105, w107, w108, w114, w115, w117, w118,
    output wire w119, w121, w127, w129, w130, w131, w133, w134
);
    assign w101 = w67;
    assign w102 = w57;
    assign w104 = w47;
    assign w105 = w42;
    assign w107 = w37;
    assign w108 = w32;
    assign w114 = w87;
    assign w115 = w82;
    assign w117 = w72;
    assign w118 = w62;
    assign w119 = w52;
    assign w121 = w77;
    assign w127 = w27;
    assign w129 = w22;
    assign w130 = w17;
    assign w131 = w12;
    assign w133 = w7;
    assign w134 = w2;
endmodule
