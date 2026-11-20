// game_control: reglas de la partida.
//  - Reloj regresivo de 1:30 (90 s). Al llegar a 0 termina el juego (game_over).
//  - Cada nivel empieza valiendo START_SCORE puntos y pierde 1 punto cada medio
//    segundo; al llegar a la meta, esos puntos se suman al score total.
//  - Al llegar a la meta se cambia de nivel automáticamente (0 -> 1 -> ... -> 5 -> 0 ...)
//    y se cuenta un nivel superado (levels_done).
//  - restart: nueva partida.
// Subsistema: Mecánicas e Integración
module game_control (
    input  wire       clk,
    input  wire       restart,        // pulso: empezar de nuevo
    input  wire       goal_hit,       // pulso: la canica llegó a la meta
    output reg  [2:0] level,          // 0 a 5 (mapa que se usa)
    output reg  [7:0] seconds_left,   // segundos que quedan (90 -> 0)
    output reg  [9:0] score,          // puntos acumulados (máx. 999)
    output reg  [6:0] levels_done,    // niveles superados (máx. 99)
    output reg        game_over
);
    localparam HALF_SEC_CYCLES = 25_000_000;  // 0.5 s a 50 MHz
    localparam START_TIME      = 90;          // 1:30 en segundos
    localparam START_SCORE     = 100;         // lo que vale un nivel al empezar
    localparam LAST_LEVEL      = 5;           // niveles 0 a 5 (6 laberintos)
    localparam MAX_SCORE       = 999;         // lo que caben 3 dígitos
    localparam MAX_LEVELS      = 99;          // lo que caben 2 dígitos

    reg [24:0] tick_count;    // cuenta ciclos hasta completar 0.5 s
    reg        half;          // vale 1 en cada segundo medio (completa 1 s)
    reg [6:0]  level_score;   // lo que vale el nivel en este momento

    initial begin
        tick_count   = 25'd0;
        half         = 1'b0;
        level        = 3'd0;
        seconds_left = START_TIME;
        score        = 10'd0;
        levels_done  = 7'd0;
        level_score  = START_SCORE;
        game_over    = 1'b0;
    end

    wire tick_half = (tick_count == HALF_SEC_CYCLES - 1);

    // Puntos totales si se llega a la meta ahora (con tope en 999)
    wire [10:0] new_score = score + level_score;

    always @(posedge clk) begin
        if (restart) begin
            tick_count   <= 25'd0;
            half         <= 1'b0;
            level        <= 3'd0;
            seconds_left <= START_TIME;
            score        <= 10'd0;
            levels_done  <= 7'd0;
            level_score  <= START_SCORE;
            game_over    <= 1'b0;
        end else if (!game_over) begin
            // Contador de medios segundos
            tick_count <= tick_half ? 25'd0 : tick_count + 1'b1;

            if (tick_half) begin
                // El nivel pierde 1 punto cada 0.5 s (sin bajar de 0)
                if (level_score > 0)
                    level_score <= level_score - 1'b1;

                // Cada 2 medios segundos pasa 1 s en el reloj
                half <= ~half;
                if (half) begin
                    if (seconds_left == 1) begin
                        seconds_left <= 8'd0;
                        game_over    <= 1'b1;
                    end else begin
                        seconds_left <= seconds_left - 1'b1;
                    end
                end
            end

            // Meta: se suman los puntos y se pasa al siguiente nivel
            // (va después del bloque anterior, así que este valor de level_score gana)
            if (goal_hit) begin
                score       <= (new_score > MAX_SCORE) ? MAX_SCORE : new_score[9:0];
                level       <= (level == LAST_LEVEL) ? 3'd0 : level + 1'b1;
                if (levels_done < MAX_LEVELS)
                    levels_done <= levels_done + 1'b1;
                level_score <= START_SCORE;
            end
        end
    end
endmodule
