// Volume II p. 49. Local-store address register and T phases.
module cc006 (
    input wire w2, w11, w20, w29, w38, w47, w56, w65, w74, w83,
    output wire w103, w117, w131, w143, w144, w149, w156, w168,
    output wire w180, w181, w182, w183, w188, w204,
    output wire w212, w213, w214, w219, w220, w221, w222
);
    wire ls_address_sample = ~w2 & ~w29;
    wire ls_addr1, ls_addr2, ls_addr3, ls_addr4, ls_addr5;

    ald_set_reset AC (ls_address_sample & w56, ls_address_sample & ~w56, ls_addr3);
    ald_set_reset AE (ls_address_sample & w47, ls_address_sample & ~w47, ls_addr4);
    ald_set_reset AF (ls_address_sample & w38, ls_address_sample & ~w38, ls_addr5);
    ald_set_reset AB (ls_address_sample & w65, ls_address_sample & ~w65, ls_addr2);
    ald_set_reset AD (ls_address_sample & ~w74, ls_address_sample & w74, ls_addr1);

    assign {w103, w117, w131, w156, w168} =
           {~ls_addr3, ~ls_addr4, ~ls_addr5, ~ls_addr2, ls_addr1};
    assign w143 = ~w2 & ~w20;           // BB
    assign w144 = ~w143;
    assign w149 = ~(w2 & w20 & w83);    // AG
    assign w181 = ~w2 & ~w29;           // AA
    assign w182 = w181;
    assign w180 = ~w181;
    assign w183 = ~w181;
    assign w188 = w11 | w29;            // BD
    assign w204 = w103 | w117 | w131;   // AH
    assign {w212, w213, w214} = {3{~w11}}; // BC
    assign w219 = ~w11 & ~w20;          // BA
    assign w220 = w219;
    assign w221 = ~w219;
    assign w222 = ~w219;
endmodule
