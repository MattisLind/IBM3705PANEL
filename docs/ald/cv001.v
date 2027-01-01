// 3705-II Volume II, page 115. SP register, key address and SAR parity.
module cv001 (
    input wire w2, w6, w10, w14, w18, w22, w26, w30, w34, w38, w42, w46,
    input wire w50, w54, w58, w62, w66, w70, w74, w78, w82, w86, w90,
    output wire w110, w111, w167, w168, w181, w182, w258, w279, w304, w339,
    output wire w346, w352, w359, w360, w364, w381, w419, w438, w439, w445, w457
);
    assign w110 = ~w2;
    assign w111 = w2;
    wire w104, w124, w403, w414;
    ald_polarity_hold AA (w10, w38, w104);
    ald_polarity_hold AB (w10, w42, w124);
    ald_polarity_hold AG (w10, ~w86, w167);
    ald_polarity_hold AF (w10, ~w82, w181);
    ald_polarity_hold AE (w10, ~w66, w359);
    ald_polarity_hold AD (w10, w62, w403);
    ald_polarity_hold AC (w10, w58, w414);
    ald_polarity_hold AH (w10, ~w90, w438);
    assign w168 = ~w167;
    assign w182 = ~w181;
    assign w360 = ~w359;
    assign w439 = ~w438;
    wire w203 = (~w104 & ~w110) | (~w111 & w18);
    wire w207 = ~w203;
    wire w223 = (~w124 & ~w110) | (~w111 & w22);
    wire w227 = ~w223;
    assign w258 = (~w110 & ~w168) | (~w111 & w54);
    assign w279 = (~w110 & ~w182) | (~w111 & w50);
    assign w304 = ~(~w207 & ~w227);
    assign w339 = ~(~w207 & ~w223);
    assign w346 = ~(~w203 & ~w227);
    assign w352 = ~(~w203 & ~w223);
    assign w364 = (~w110 & ~w360) | (~w111 & w46);
    assign w381 = (~w110 & ~w403) | (~w111 & w34);
    assign w419 = (~w110 & ~w414) | (~w111 & w30);
    assign w445 = ^{w26, w30, w34, w46, w50, w54, w70, w74, w78};
    assign w457 = ~w14 | (w6 ^ w18 ^ w22);
endmodule
