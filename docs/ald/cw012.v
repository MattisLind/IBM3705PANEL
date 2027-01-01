// 3705-II Volume IIa, page 7. Normal ROS matrix and fourth-bank overlay.
// Supply logical bytes after combining the two physical arrays.
module cw012 #(parameter ROM_FILE = "") (
    input wire w2, w9, w16, w23, w30, w37, w44, w51, w58, w65, w72, w79,
    output wire w366, w370, w374, w378, w404, w467, w475, w483
);
    reg [7:0] ros [0:1023];
    initial if (ROM_FILE != "") $readmemh(ROM_FILE, ros);
    wire [7:0] w160 = {w30, w37, w44, w51, w58, w65, w72, w79};
    wire [7:0] data = ({8{w23}} & ros[{2'd0, w160}]) |
                      ({8{w16}} & ros[{2'd1, w160}]) |
                      ({8{w9}}  & ros[{2'd2, w160}]) |
                      ({8{w2}}  & ros[{2'd3, w160}]);
    assign {w483, w475, w467, w404, w366, w370, w374, w378} = data;
endmodule
