// 3705-II Volume IIa, page 113. Four nine-bit priority registers.
// A0 through A3 are individual register selects.
module cx008 (
    input wire w2, w8, w14, w20, w26, w32, w38, w44, w50, w56, w62, w68, w74, w80,
    output wire w113, w128, w143, w158, w173, w188, w213, w228, w243
);
    wire [3:0] select_reg = {w26, w20, w14, w8};
    reg [8:0] priority_reg [0:3];
    wire [8:0] data [0:3];
    for (genvar i=0; i<4; i=i+1) begin : bank
        always @(posedge w2)
            if (select_reg[i])
                priority_reg[i] <= {w32, w38, w44, w50, w56, w62, w68, w74, w80};
        assign data[i] = select_reg[i] ? priority_reg[i] : 9'b0;
    end
    assign {w213, w158, w243, w188, w143, w228, w173, w128, w113} =
        data[0] | data[1] | data[2] | data[3];
endmodule
