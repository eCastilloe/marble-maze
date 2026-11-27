// enemy_rom: ruta de patrulla de los 2 enemigos en cada nivel (en casillas).
// Cada enemigo va y viene en línea recta entre el punto A y el punto B.
// Todas las rutas van sobre piso (sin paredes, hoyos ni meta) y lejos de la salida.
// Dificultad progresiva: los niveles 1 y 2 tienen un enemigo lento; los niveles 3 a 6
// tienen dos, y en los niveles 4 a 6 van al doble de velocidad.
// Subsistema: Mecánicas e Integración
module enemy_rom (
    input  wire [2:0] level,
    output reg        on0, on1,         // 1 = el enemigo existe en este nivel
    output reg  [4:0] ax0, bx0, ax1, bx1,   // columnas de los puntos A y B (0..19)
    output reg  [3:0] ay0, by0, ay1, by1,   // filas de los puntos A y B (0..14)
    output reg  [1:0] speed             // píxeles por cuadro (1 o 2)
);
    always @(*) begin
        // Por defecto: enemigo 1 apagado (así no quedan latches)
        on1 = 1'b0;  ax1 = 5'd0;  ay1 = 4'd0;  bx1 = 5'd0;  by1 = 4'd0;
        case (level)
            3'd1: begin   // nivel 2
                on0 = 1'b1;  ax0 = 5'd8;   ay0 = 4'd12;  bx0 = 5'd16;  by0 = 4'd12;
                speed = 2'd1;
            end
            3'd2: begin   // nivel 3
                on0 = 1'b1;  ax0 = 5'd13;  ay0 = 4'd2;   bx0 = 5'd13;  by0 = 4'd8;
                on1 = 1'b1;  ax1 = 5'd13;  ay1 = 4'd10;  bx1 = 5'd18;  by1 = 4'd10;
                speed = 2'd1;
            end
            3'd3: begin   // nivel 4
                on0 = 1'b1;  ax0 = 5'd7;   ay0 = 4'd11;  bx0 = 5'd14;  by0 = 4'd11;
                on1 = 1'b1;  ax1 = 5'd18;  ay1 = 4'd6;   bx1 = 5'd18;  by1 = 4'd11;
                speed = 2'd2;
            end
            3'd4: begin   // nivel 5
                on0 = 1'b1;  ax0 = 5'd1;   ay0 = 4'd9;   bx0 = 5'd7;   by0 = 4'd9;
                on1 = 1'b1;  ax1 = 5'd9;   ay1 = 4'd5;   bx1 = 5'd15;  by1 = 4'd5;
                speed = 2'd2;
            end
            3'd5: begin   // nivel 6
                on0 = 1'b1;  ax0 = 5'd12;  ay0 = 4'd8;   bx0 = 5'd16;  by0 = 4'd8;
                on1 = 1'b1;  ax1 = 5'd1;   ay1 = 4'd12;  bx1 = 5'd7;   by1 = 4'd12;
                speed = 2'd2;
            end
            default: begin   // nivel 1
                on0 = 1'b1;  ax0 = 5'd17;  ay0 = 4'd2;   bx0 = 5'd17;  by0 = 4'd12;
                speed = 2'd1;
            end
        endcase
    end
endmodule
