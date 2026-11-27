// diamond_rom: posiciones posibles de los 3 diamantes de cada nivel (en casillas).
// Cada diamante tiene 4 casillas candidatas y pick (0..3, sale del LFSR) elige una.
// Así cada nivel tiene 4 x 4 x 4 = 64 acomodos distintos.
// Todas las candidatas se revisaron con un script (búsqueda en anchura desde la salida):
//  - son piso y se alcanzan desde la salida sin pasar por hoyos ni por la meta;
//  - no están en la ruta de un enemigo ni junto a la salida;
//  - cada diamante usa su propia franja de columnas (1-5, 7-12 y 14-18), así que dos
//    diamantes nunca caen en la misma casilla ni quedan pegados.
// Subsistema: Gráficos y VGA
module diamond_rom (
    input  wire [2:0] level,
    input  wire [1:0] pick0, pick1, pick2,  // candidata elegida para cada diamante
    output reg  [4:0] x0, x1, x2,           // columna de cada diamante (0..19)
    output reg  [3:0] y0, y1, y2            // fila de cada diamante (0..14)
);
    always @(*) begin
        // Diamante 0 (columnas 1-5)
        case ({level, pick0})
            {3'd0, 2'd0}: begin x0 = 5'd5;    y0 = 4'd3;   end   // nivel 1
            {3'd0, 2'd1}: begin x0 = 5'd1;    y0 = 4'd13;  end
            {3'd0, 2'd2}: begin x0 = 5'd5;    y0 = 4'd10;  end
            {3'd0, 2'd3}: begin x0 = 5'd1;    y0 = 4'd6;   end
            {3'd1, 2'd0}: begin x0 = 5'd3;    y0 = 4'd6;   end   // nivel 2
            {3'd1, 2'd1}: begin x0 = 5'd5;    y0 = 4'd13;  end
            {3'd1, 2'd2}: begin x0 = 5'd5;    y0 = 4'd1;   end
            {3'd1, 2'd3}: begin x0 = 5'd1;    y0 = 4'd11;  end
            {3'd2, 2'd0}: begin x0 = 5'd4;    y0 = 4'd13;  end   // nivel 3
            {3'd2, 2'd1}: begin x0 = 5'd5;    y0 = 4'd1;   end
            {3'd2, 2'd2}: begin x0 = 5'd1;    y0 = 4'd7;   end
            {3'd2, 2'd3}: begin x0 = 5'd5;    y0 = 4'd9;   end
            {3'd3, 2'd0}: begin x0 = 5'd1;    y0 = 4'd13;  end   // nivel 4
            {3'd3, 2'd1}: begin x0 = 5'd5;    y0 = 4'd1;   end
            {3'd3, 2'd2}: begin x0 = 5'd5;    y0 = 4'd9;   end
            {3'd3, 2'd3}: begin x0 = 5'd1;    y0 = 4'd5;   end
            {3'd4, 2'd0}: begin x0 = 5'd5;    y0 = 4'd13;  end   // nivel 5
            {3'd4, 2'd1}: begin x0 = 5'd1;    y0 = 4'd4;   end
            {3'd4, 2'd2}: begin x0 = 5'd5;    y0 = 4'd1;   end
            {3'd4, 2'd3}: begin x0 = 5'd5;    y0 = 4'd7;   end
            {3'd5, 2'd0}: begin x0 = 5'd1;    y0 = 4'd13;  end   // nivel 6
            {3'd5, 2'd1}: begin x0 = 5'd5;    y0 = 4'd1;   end
            {3'd5, 2'd2}: begin x0 = 5'd4;    y0 = 4'd8;   end
            {3'd5, 2'd3}: begin x0 = 5'd1;    y0 = 4'd4;   end
            default:      begin x0 = 5'd5;    y0 = 4'd3;   end
        endcase

        // Diamante 1 (columnas 7-12)
        case ({level, pick1})
            {3'd0, 2'd0}: begin x1 = 5'd10;   y1 = 4'd4;   end   // nivel 1
            {3'd0, 2'd1}: begin x1 = 5'd7;    y1 = 4'd13;  end
            {3'd0, 2'd2}: begin x1 = 5'd12;   y1 = 4'd11;  end
            {3'd0, 2'd3}: begin x1 = 5'd12;   y1 = 4'd1;   end
            {3'd1, 2'd0}: begin x1 = 5'd9;    y1 = 4'd3;   end   // nivel 2
            {3'd1, 2'd1}: begin x1 = 5'd12;   y1 = 4'd13;  end
            {3'd1, 2'd2}: begin x1 = 5'd7;    y1 = 4'd10;  end
            {3'd1, 2'd3}: begin x1 = 5'd12;   y1 = 4'd7;   end
            {3'd2, 2'd0}: begin x1 = 5'd9;    y1 = 4'd1;   end   // nivel 3
            {3'd2, 2'd1}: begin x1 = 5'd12;   y1 = 4'd13;  end
            {3'd2, 2'd2}: begin x1 = 5'd7;    y1 = 4'd9;   end
            {3'd2, 2'd3}: begin x1 = 5'd11;   y1 = 4'd6;   end
            {3'd3, 2'd0}: begin x1 = 5'd8;    y1 = 4'd1;   end   // nivel 4
            {3'd3, 2'd1}: begin x1 = 5'd12;   y1 = 4'd13;  end
            {3'd3, 2'd2}: begin x1 = 5'd7;    y1 = 4'd9;   end
            {3'd3, 2'd3}: begin x1 = 5'd12;   y1 = 4'd5;   end
            {3'd4, 2'd0}: begin x1 = 5'd10;   y1 = 4'd13;  end   // nivel 5
            {3'd4, 2'd1}: begin x1 = 5'd7;    y1 = 4'd1;   end
            {3'd4, 2'd2}: begin x1 = 5'd12;   y1 = 4'd6;   end
            {3'd4, 2'd3}: begin x1 = 5'd7;    y1 = 4'd8;   end
            {3'd5, 2'd0}: begin x1 = 5'd8;    y1 = 4'd1;   end   // nivel 6
            {3'd5, 2'd1}: begin x1 = 5'd12;   y1 = 4'd13;  end
            {3'd5, 2'd2}: begin x1 = 5'd7;    y1 = 4'd9;   end
            {3'd5, 2'd3}: begin x1 = 5'd12;   y1 = 4'd5;   end
            default:      begin x1 = 5'd10;   y1 = 4'd4;   end
        endcase

        // Diamante 2 (columnas 14-18)
        case ({level, pick2})
            {3'd0, 2'd0}: begin x2 = 5'd17;   y2 = 4'd13;  end   // nivel 1
            {3'd0, 2'd1}: begin x2 = 5'd14;   y2 = 4'd1;   end
            {3'd0, 2'd2}: begin x2 = 5'd18;   y2 = 4'd6;   end
            {3'd0, 2'd3}: begin x2 = 5'd14;   y2 = 4'd9;   end
            {3'd1, 2'd0}: begin x2 = 5'd17;   y2 = 4'd8;   end   // nivel 2
            {3'd1, 2'd1}: begin x2 = 5'd14;   y2 = 4'd1;   end
            {3'd1, 2'd2}: begin x2 = 5'd15;   y2 = 4'd13;  end
            {3'd1, 2'd3}: begin x2 = 5'd18;   y2 = 4'd3;   end
            {3'd2, 2'd0}: begin x2 = 5'd16;   y2 = 4'd6;   end   // nivel 3
            {3'd2, 2'd1}: begin x2 = 5'd14;   y2 = 4'd13;  end
            {3'd2, 2'd2}: begin x2 = 5'd18;   y2 = 4'd1;   end
            {3'd2, 2'd3}: begin x2 = 5'd18;   y2 = 4'd11;  end
            {3'd3, 2'd0}: begin x2 = 5'd18;   y2 = 4'd13;  end   // nivel 4
            {3'd3, 2'd1}: begin x2 = 5'd14;   y2 = 4'd1;   end
            {3'd3, 2'd2}: begin x2 = 5'd17;   y2 = 4'd6;   end
            {3'd3, 2'd3}: begin x2 = 5'd14;   y2 = 4'd9;   end
            {3'd4, 2'd0}: begin x2 = 5'd18;   y2 = 4'd5;   end   // nivel 5
            {3'd4, 2'd1}: begin x2 = 5'd14;   y2 = 4'd13;  end
            {3'd4, 2'd2}: begin x2 = 5'd14;   y2 = 4'd1;   end
            {3'd4, 2'd3}: begin x2 = 5'd18;   y2 = 4'd11;  end
            {3'd5, 2'd0}: begin x2 = 5'd18;   y2 = 4'd9;   end   // nivel 6
            {3'd5, 2'd1}: begin x2 = 5'd14;   y2 = 4'd1;   end
            {3'd5, 2'd2}: begin x2 = 5'd14;   y2 = 4'd13;  end
            {3'd5, 2'd3}: begin x2 = 5'd18;   y2 = 4'd3;   end
            default:      begin x2 = 5'd17;   y2 = 4'd13;  end
        endcase
    end
endmodule
