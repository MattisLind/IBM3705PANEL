// 3705-II Volume III, page 89. SAR connectors and byte 1 parity.
module ds001 (
    input wire w2, w6, w10, w14, w18, w22, w26, w30, w34, w38,
    input wire w42, w46, w50, w54, w58, w62, w66, w70, w74, w78,
    output wire w201, w203, w204, w205, w207, w208, w243, w244, w246, w247,
    output wire w248, w250, w279, w301, w302, w304, w305, w307, w308
);
    assign w201 = w18;
    assign w203 = w22;
    assign w204 = w26;
    assign w205 = w30;
    assign w207 = w34;
    assign w208 = w38;
    assign w243 = w6;
    assign w244 = w42;
    assign w246 = w50;
    assign w247 = w54;
    assign w248 = w58;
    assign w250 = w62;
    assign w301 = w66;
    assign w302 = w70;
    assign w304 = w74;
    assign w305 = w2;
    assign w307 = w10;
    assign w308 = w14;
    assign w279 = ^{w46, w50, w54, w58, w62, w66, w70, w74, w78};
endmodule
