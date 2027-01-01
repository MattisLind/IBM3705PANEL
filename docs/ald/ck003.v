// 3705-II Volume II, PDF page 63. Parity checks and ALU or B-register errors.
module ck003 (
    input wire w2, w5, w8, w11, w14, w17, w20, w23,
    input wire w26, w29, w32, w35, w38, w41, w44, w47,
    input wire w50, w53, w56, w59, w62, w65, w68, w71,
    input wire w74, w77, w80,
    output wire w153, w161, w169, w177, w185, w253, w261, w269,
    output wire w302, w306, w337, w341, w349, w353
);
    wire w102, w109, w116, w123, w127, w135, w216, w223;
    assign w102 = w32 | w53; // CB
    assign w109 = ~(~w17 & (w11 | w29)); // CA
    assign w116 = w2 | w50; // AE
    assign w123 = ~w41 | ~w35; // BB
    assign w127 = ~w123; // BB
    assign w135 = ~(~w8 & ~w26 & (w11 | w29)); // AG

    // AB, AD and AC have a separate S terminal. Treat N as a
    // negative input on the C terminal and on AA's two T0 gates.
    reg w203, w238, w245;
    always @* begin
        if (w5)
            {w203, w238, w245} = 3'b111;
        else if (!w109)
            {w203, w238, w245} = ~{w102, w65, w59};
    end
    assign w216 = ~w116; // AF
    ald_set_reset AA (w5 | (w123 & ~w17), w127 & ~w17, w223);

    assign w153 = ~(~w11 & ~w23 & ~w74); // BG
    assign w161 = ~(~w11 & ~w23 & ~w68); // BD
    assign w169 = ~w44 | ~w47 | ~w80; // BH
    assign w177 = ~(~w14 & ~w20 & ~w80); // BE
    assign w185 = ~(~w14 & ~w20 & ~w44); // BA
    assign w253 = ~(~w14 & ~w20 & ~w47); // AH
    assign w261 = ~(~w20 & ~w38 & ~w77); // BF
    assign w269 = ~(~w20 & ~w38 & ~w71); // BC

    assign w302 = (~w203 & ~w20) | (~w216 & ~w223 & ~w135); // FC
    assign w306 = ~w302; // FC
    assign w337 = (~w238 & ~w20) | (~w62 & ~w223 & ~w135); // FL
    assign w341 = ~w337; // FL
    assign w349 = (~w245 & ~w20) | (~w56 & ~w223 & ~w135); // FE
    assign w353 = ~w349; // FE
endmodule
