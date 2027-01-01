// IBM 3705-II Volume II, PDF page 62. Output 78 error-injection mask.
module ck002 (
    input wire w2, w11, w20, w29, w38, w47, w56, w65, w74, w83,
    output wire w204, w211, w218, w225, w232, w239, w246, w253
);
    wire w103, w110, w117, w125, w131, w138, w145, w153;

    // PH has both data and output wedges, which cancel at the sheet wire.
    ald_polarity_hold CL (w2, w20, w103);
    ald_polarity_hold CK (w2, w29, w110);
    ald_polarity_hold CJ (w2, w38, w117);
    ald_polarity_hold CH (w2, w47, w125);
    ald_polarity_hold CD (w2, w56, w131);
    ald_polarity_hold CC (w2, w65, w138);
    ald_polarity_hold CB (w2, w74, w145);
    ald_polarity_hold CA (w2, w83, w153);

    assign w204 = ~w11 & ~w103;  // DL
    assign w211 = ~w11 & ~w110;  // DK
    assign w218 = ~w11 & ~w117;  // DJ
    assign w225 = ~w11 & ~w125;  // DH
    assign w232 = ~w11 & ~w131;  // DD
    assign w239 = ~w11 & ~w138;  // DC
    assign w246 = ~w11 & ~w145;  // DB
    assign w253 = ~w11 & ~w153;  // DA
endmodule
