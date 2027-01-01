// 3705-II ALD AP010, Volume II, PDF page 33.
// Program display, stops, wait and test
module ap010 (
    input wire w2, w10, w18, w26, w34, w42, w50,
    input wire w58, w66, w74, w82,
    output wire w304, program_display, program_stop, wait_lamp, test_lamp, hard_stop
);
    wire w208 = w58 | w50;
    wire w214 = w74 | w66;
    wire w102 = w18 | w42;
    wire w174 = w18 | w208;
    wire w179 = w18 | w214;
    wire w184 = w18 | w26;
    // OR-ID, low-true driver outputs with valid rails.
    wire w156 = ~(w34 & ~w82 & w174);
    wire w162 = ~(w34 & ~w82 & w179);
    wire w168 = ~(w34 & ~w82 & w184);
    wire w202 = ~(w34 & ~w82 & w102);
    assign w304 = w202; // unused SCR to AU001
    // CR and IND paths, with phases represented as enables.
    assign program_display = w10 & ~w168;
    assign wait_lamp = w2 & ~w156;
    assign program_stop = w10 & ~w156;
    assign hard_stop = w2 & ~w162;
    assign test_lamp = w10 & ~w162;
endmodule
