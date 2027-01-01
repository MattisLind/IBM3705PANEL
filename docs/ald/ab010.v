// 3705-II ALD AB010, Volume II, PDF pages 18–19.
// Physical cable paths by board and frame
module ab010 (
    input wire remote, ca4_base, cs2_base, cs3_base, ca_base,
    input wire ca4_first,
    input wire [1:3] cs2_exp, cs3_exp, ca_exp,
    output wire [1:9] b1, a3, a4, first_b4,
    output wire [1:8] exp1_a3, exp2_a3, exp3_a3,
    output wire [1:8] exp1_a4, exp2_a4, exp3_a4
);
    // Traverse B1, A3, A4, then first B4 and each expansion A3/A4.
    // Cable   CCU     B1/B4/A4    A3 (CS)    Last termination
    //   1     B4 V4   A2 -> A4    V3 -> Z4
    //   2     B4 U4   B2 -> B4    V4 -> Z5   A4 B4 5862885
    //   3     B4 V5   C2 -> C4    V5 -> Z6   A4 C4 5862884
    //   4     B3 A4   C3 -> C5    B3 -> Z3   CS-3 only on A3
    //   5     B4 U5   A3 -> A5    B5 -> Z1   CS-3 only on A3
    //   6     B3 A5   B3 -> B5    B4 -> Z2   A4 B5 5862884 (CS-3 only on A3)
    //   7     B3 A2               A4 -> A2   A3 A2 5862884
    //   8     B3 A3               A5 -> A3
    //   9     B4 A5   Y3 -> Y2               remote B1 only
    //
    // A set bit means the cable visits this installed board.
    // Blank cells are bypassed. A4 includes dummy boards.
    assign b1 = {{6{remote | ca4_base}}, 2'b00, remote};
    assign a3 = cs3_base ? 9'b111111110 : cs2_base ? 9'b111000110 : 0;
    assign a4 = {{6{ca_base}}, 3'b000};
    assign first_b4 = {{6{ca4_first}}, 3'b000};
    function [1:8] cs_path;
        input type2, type3;
        begin
            cs_path = type3 ? 8'hff : type2 ? 8'b11100011 : 0;
        end
    endfunction
    assign exp1_a3 = cs_path(cs2_exp[1], cs3_exp[1]);
    assign exp2_a3 = cs_path(cs2_exp[2], cs3_exp[2]);
    assign exp3_a3 = cs_path(cs2_exp[3], cs3_exp[3]);
    assign exp1_a4 = {{6{ca_exp[1]}}, 2'b00};
    assign exp2_a4 = {{6{ca_exp[2]}}, 2'b00};
    assign exp3_a4 = {{6{ca_exp[3]}}, 2'b00};
endmodule
