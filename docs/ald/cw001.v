// 3705-II Volume IIa, page 5. Alternate bootstrap ROS.
// Supply 256 big-endian words in readmemh format. w16 is service only.
module cw001 #(parameter ROM_FILE = "") (
    input wire w2, w9, w16, w23, w30, w37, w44, w51, w58, w65, w72, w79, w86,
    output wire w160, w404, w412, w420, w428, w436, w444, w452, w460
);
    reg [15:0] ros [0:255];
    initial if (ROM_FILE != "") $readmemh(ROM_FILE, ros);
    wire [7:0] w104 = {w37, w44, w51, w58, w65, w72, w79, w86};
    wire [15:0] word_data = ros[w104];
    wire [7:0] data = w30 ? word_data[7:0] : word_data[15:8];
    assign w160 = ~w9 & w23;
    assign {w460, w452, w444, w436, w428, w420, w412, w404} =
        (~w2 & ~w9) ? data : 8'b0;
endmodule
