// 3705-II Volume II, page 119. Protection key buffers.
// Each MREG has four one-hot address terminals. w37, w44, w51 float
// on the drawing. Drive these spare selects low for normal operation.
module cv041 (
    input wire w2, w9, w16, w23, w30, w37, w44, w51, w58, w65, w72, w79,
    output wire w112, w127, w143, w158, w172, w186
);
    wire [3:0] sel0 = {w30, w23, w16, w9};
    wire [3:0] sel1 = {w2, w51, w44, w37};
    reg [2:0] bank0 [0:3], bank1 [0:3];
    integer i;
    always @(posedge w79)
        for (i=0; i<4; i=i+1) begin
            if (sel0[i]) bank0[i] <= {w58, w65, w72};
            if (sel1[i]) bank1[i] <= {w58, w65, w72};
        end
    wire [2:0] q0 [0:3], q1 [0:3];
    for (genvar j=0; j<4; j=j+1) begin : read_key
        assign q0[j] = sel0[j] ? bank0[j] : 3'b0;
        assign q1[j] = sel1[j] ? bank1[j] : 3'b0;
    end
    assign {w143, w127, w112} = q0[0] | q0[1] | q0[2] | q0[3];
    assign {w186, w172, w158} = q1[0] | q1[1] | q1[2] | q1[3];
endmodule
