// 3705-II Volume III, page 4. Connector wiring.
module db101 (
    input wire w2, w7, w12, w17, w22, w27, w32, w37, w42, w47,
    input wire w52, w57, w62, w67, w72, w77, w82, w87,
    output wire w201, w202, w203, w204, w205, w206, w207, w208, w243, w244,
    output wire w245, w246, w247, w248, w249, w250, w301, w302, w303, w304,
    output wire w305, w306, w307, w308
);
    wire w102, w109, w116, w123, w130, w137, w144, w151, w158, w165;
    wire w172, w179, w186, w257, w262, w267, w272;
    assign w102 = w2;
    assign w109 = w7;
    assign w116 = w27;
    assign w123 = w17;
    assign w130 = w12;
    assign w137 = w22;
    assign w144 = w37;
    assign w151 = w42;
    assign w158 = w47;
    assign w165 = w52;
    assign w172 = w57;
    assign w179 = w62;
    assign w186 = w87;
    assign w257 = w67;
    assign w262 = w72;
    assign w267 = w77;
    assign w272 = w32;
    assign w201 = w102;
    assign w202 = w109;
    assign w203 = 1'b0;
    assign w204 = w116;
    assign w205 = w123;
    assign w206 = w130;
    assign w207 = 1'b0;
    assign w208 = w137;
    assign w243 = w144;
    assign w244 = 1'b0;
    assign w245 = w151;
    assign w246 = w158;
    assign w247 = w165;
    assign w248 = 1'b0;
    assign w249 = w172;
    assign w250 = w179;
    assign w301 = w186;
    assign w302 = w257;
    assign w303 = 1'b0;
    assign w304 = w262;
    assign w305 = w82;
    assign w306 = 1'b0;
    assign w307 = w267;
    assign w308 = w272;
endmodule
