// 3705-II Volume IIa, page 110. Scanner counter.
// Equal J/K inputs toggle on the falling edge of the inverted C3 pulse.
// The resistor at w120 is modeled as a low, enabling the first stage.
module cx005 (
    input wire w2, w12,
    output reg w204, w304, w504, w513, w522,
    output wire w206, w214, w306, w322, w506, w533
);
    reg w320, w531, bit6;
    assign w206 = ~w204;
    assign w214 = ~bit6;
    assign w306 = ~w304;
    assign w322 = ~w320;
    assign w506 = ~w504;
    assign w533 = ~w531;
    wire w107 = ~(~w206 & ~w506 & ~w306);
    wire w113 = ~(~w513 | (~w322 & ~w533));
    wire w311 = ~(~w206 & ~w506 & ~w306 & ~w214);
    wire w221 = ~(~w311 & ~w113);
    wire w402 = ~(~w206 & ~w306);
    wire w407 = ~(~w311 & ~w531);
    wire w412 = ~(~w311 & ~w322);
    wire w417 = ~(~w311 & ~w320);
    always @(posedge w12 or posedge w2)
        if (w2)
            {w204, w304, w504, bit6, w320, w513, w522, w531} <= 8'b0;
        else begin
            w204 <= ~w204;
            if (~w206) w304 <= ~w304;
            if (~w402) w504 <= ~w504;
            if (~w107) bit6 <= ~bit6;
            if (~w221) w320 <= ~w320;
            if (~w407) w513 <= ~w513;
            if (~w412) w522 <= ~w522;
            if (~w417) w531 <= ~w531;
        end
endmodule
