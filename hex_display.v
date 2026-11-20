// hex_display: muestra 6 dígitos hexadecimales en HEX5..HEX0.
// value[23:20] -> HEX5 ... value[3:0] -> HEX0. Segmentos activos en bajo, punto apagado.
// Subsistema: Mecánicas e Integración
module hex_display (
    input  wire [23:0] value,
    output wire [7:0]  hex0,
    output wire [7:0]  hex1,
    output wire [7:0]  hex2,
    output wire [7:0]  hex3,
    output wire [7:0]  hex4,
    output wire [7:0]  hex5
);
    // Dígito -> segmentos {dp, g, f, e, d, c, b, a}
    function [7:0] seg;
        input [3:0] digit;
        case (digit)
            4'h0: seg = 8'hC0;  4'h1: seg = 8'hF9;  4'h2: seg = 8'hA4;  4'h3: seg = 8'hB0;
            4'h4: seg = 8'h99;  4'h5: seg = 8'h92;  4'h6: seg = 8'h82;  4'h7: seg = 8'hF8;
            4'h8: seg = 8'h80;  4'h9: seg = 8'h90;  4'hA: seg = 8'h88;  4'hB: seg = 8'h83;
            4'hC: seg = 8'hC6;  4'hD: seg = 8'hA1;  4'hE: seg = 8'h86;  default: seg = 8'h8E;
        endcase
    endfunction

    assign hex0 = seg(value[3:0]);
    assign hex1 = seg(value[7:4]);
    assign hex2 = seg(value[11:8]);
    assign hex3 = seg(value[15:12]);
    assign hex4 = seg(value[19:16]);
    assign hex5 = seg(value[23:20]);
endmodule
