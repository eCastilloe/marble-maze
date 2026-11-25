// diamond_rom: posición de los 3 diamantes de cada nivel (en casillas).
// Todas están sobre piso y se pueden alcanzar sin caer en un hoyo.
// Subsistema: Gráficos y VGA
module diamond_rom (
    input  wire [2:0] level,
    output reg  [4:0] x0, x1, x2,    // columna de cada diamante (0..19)
    output reg  [3:0] y0, y1, y2     // fila de cada diamante (0..14)
);
    always @(*) begin
        case (level)
            3'd1: begin   // nivel 2
                x0 = 5'd9;   y0 = 4'd3;
                x1 = 5'd3;   y1 = 4'd6;
                x2 = 5'd17;  y2 = 4'd8;
            end
            3'd2: begin   // nivel 3
                x0 = 5'd9;   y0 = 4'd1;
                x1 = 5'd16;  y1 = 4'd6;
                x2 = 5'd4;   y2 = 4'd13;
            end
            3'd3: begin   // nivel 4
                x0 = 5'd8;   y0 = 4'd1;
                x1 = 5'd1;   y1 = 4'd13;
                x2 = 5'd18;  y2 = 4'd10;
            end
            3'd4: begin   // nivel 5
                x0 = 5'd6;   y0 = 4'd1;
                x1 = 5'd10;  y1 = 4'd13;
                x2 = 5'd18;  y2 = 4'd5;
            end
            3'd5: begin   // nivel 6
                x0 = 5'd1;   y0 = 4'd13;
                x1 = 5'd8;   y1 = 4'd1;
                x2 = 5'd18;  y2 = 4'd9;
            end
            default: begin   // nivel 1
                x0 = 5'd5;   y0 = 4'd3;
                x1 = 5'd10;  y1 = 4'd4;
                x2 = 5'd9;   y2 = 4'd13;
            end
        endcase
    end
endmodule
