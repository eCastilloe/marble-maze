// game_control: reglas de la partida, con una FSM de 5 estados:
//    START (pantalla de inicio) --KEY[0]--> PLAYING
//    PLAYING --hoyo o enemigo--> HIT (pantalla roja 0.5 s, se pierde una vida)
//    HIT --quedan vidas--> PLAYING      HIT --sin vidas--> GAME_OVER
//    PLAYING --tiempo en 0--> GAME_OVER
//    PLAYING --meta del último nivel--> WIN (pantalla de victoria)
//    En cualquier estado que no sea START, KEY[0] reinicia todo y regresa a START.
//  - 3 vidas por partida: cada choque quita una.
//  - Reloj regresivo de 2:00 (120 s). Corre en PLAYING y en HIT (chocar cuesta tiempo);
//    al llegar a 0 termina el juego.
//  - Cada nivel empieza valiendo START_SCORE puntos y pierde 1 punto cada medio
//    segundo; al llegar a la meta, esos puntos se suman al score total.
//  - Al llegar a la meta se pasa al siguiente nivel (0 -> 1 -> ... -> 5). En el
//    último nivel se gana.
// Subsistema: Mecánicas e Integración
module game_control (
    input  wire       clk,
    input  wire       button,         // pulso de KEY[0]: empezar o volver al inicio
    input  wire       goal_hit,       // pulso: la canica llegó a la meta
    input  wire       crash,          // pulso: la canica cayó en un hoyo o chocó con un enemigo
    output reg  [2:0] level,          // 0 a 5 (mapa que se usa)
    output reg  [7:0] seconds_left,   // segundos que quedan (120 -> 0)
    output reg  [9:0] score,          // puntos acumulados (máx. 999)
    output reg  [6:0] levels_done,    // niveles superados (máx. 6)
    output reg  [1:0] lives,          // vidas que quedan (3 -> 0)
    output wire       start_screen,   // 1 = se muestra la pantalla de inicio
    output wire       playing,        // 1 = la canica y los enemigos se pueden mover
    output wire       hit_flash,      // 1 = estado HIT (la pantalla parpadea en rojo)
    output wire       game_over,      // 1 = se acabó el tiempo
    output wire       win             // 1 = se completó el último nivel
);
    // Estados de la partida. START vale 0: es el estado con el que arranca la FPGA.
    localparam S_START = 3'd0, S_PLAYING = 3'd1, S_HIT = 3'd2,
               S_GAME_OVER = 3'd3, S_WIN = 3'd4;

    localparam HALF_SEC_CYCLES = 25_000_000;  // 0.5 s a 50 MHz
    localparam HIT_CYCLES      = 25_000_000;  // duración del destello rojo (0.5 s)
    localparam START_TIME      = 120;         // 2:00 en segundos
    localparam START_LIVES     = 3;
    localparam START_SCORE     = 100;         // lo que vale un nivel al empezar
    localparam LAST_LEVEL      = 5;           // niveles 0 a 5 (6 laberintos)
    localparam MAX_SCORE       = 999;         // lo que caben 3 dígitos

    reg [24:0] tick_count;    // cuenta ciclos hasta completar 0.5 s
    reg        half;          // vale 1 en cada segundo medio (completa 1 s)
    reg [24:0] hit_count;     // cuánto lleva el destello rojo
    reg [6:0]  level_score;   // lo que vale el nivel en este momento

    // syn_encoding = "user": Quartus usa los códigos de arriba tal cual. Sin esto, la
    // FSM se re-codifica en one-hot y Quartus elegía PLAYING como el estado de
    // encendido (todo en 0), así que al cargar el juego no salía la pantalla de inicio.
    (* syn_encoding = "user" *) reg [2:0] state;

    initial begin
        tick_count   = 25'd0;
        half         = 1'b0;
        hit_count    = 25'd0;
        level        = 3'd0;
        seconds_left = START_TIME;
        score        = 10'd0;
        levels_done  = 7'd0;
        lives        = START_LIVES;
        level_score  = START_SCORE;
        state        = S_START;     // al configurar la FPGA aparece la pantalla de inicio
    end

    assign start_screen = (state == S_START);
    assign playing      = (state == S_PLAYING);
    assign hit_flash    = (state == S_HIT);
    assign game_over    = (state == S_GAME_OVER);
    assign win          = (state == S_WIN);

    wire tick_half  = (tick_count == HALF_SEC_CYCLES - 1);
    wire clock_runs = (state == S_PLAYING) || (state == S_HIT);

    // Puntos totales si se llega a la meta ahora (con tope en 999)
    wire [10:0] new_score = score + level_score;

    always @(posedge clk) begin
        // el orden de los if es la prioridad: primero el botón
        if (button && state == S_START) begin
            state <= S_PLAYING;                 // empieza la partida
        end else if (button) begin
            // A media partida o en una pantalla final: todo de nuevo y a la pantalla de inicio
            tick_count   <= 25'd0;
            half         <= 1'b0;
            hit_count    <= 25'd0;
            level        <= 3'd0;
            seconds_left <= START_TIME;
            score        <= 10'd0;
            levels_done  <= 7'd0;
            lives        <= START_LIVES;
            level_score  <= START_SCORE;
            state        <= S_START;
        end else if (state > S_WIN) begin
            state <= S_START;                   // código inválido (no debería pasar)
        end else if (clock_runs) begin
            // Contador de medios segundos
            tick_count <= tick_half ? 25'd0 : tick_count + 1'b1;

            if (tick_half) begin
                // El nivel pierde 1 punto cada 0.5 s (sin bajar de 0)
                if (level_score > 0)
                    level_score <= level_score - 1'b1;

                // Cada 2 medios segundos pasa 1 s en el reloj
                half <= ~half;
                // half va alternando, así que esto pasa cada dos medios segundos
                if (half)
                    seconds_left <= seconds_left - 1'b1;
            end

            if (tick_half && half && seconds_left == 1) begin
                // Se acabó el tiempo (tiene prioridad sobre todo lo demás)
                state <= S_GAME_OVER;
            end else if (state == S_HIT) begin
                // Destello rojo: al terminar se sigue jugando, o se pierde si ya no hay vidas
                if (hit_count == HIT_CYCLES - 1) begin
                    hit_count <= 25'd0;
                    state     <= (lives == 2'd0) ? S_GAME_OVER : S_PLAYING;
                end else begin
                    hit_count <= hit_count + 1'b1;
                end
            end else if (goal_hit) begin
                // Meta: se suman los puntos y se pasa al siguiente nivel (o se gana)
                // (va después del bloque del reloj, así que este valor de level_score gana)
                score       <= (new_score > MAX_SCORE) ? MAX_SCORE : new_score[9:0];
                levels_done <= levels_done + 1'b1;
                level_score <= START_SCORE;
                if (level == LAST_LEVEL)
                    state <= S_WIN;
                else
                    level <= level + 1'b1;
            end else if (crash) begin
                // aquí solo se llega jugando, en HIT se queda en el if de arriba
                lives <= lives - 1'b1;
                state <= S_HIT;
            end
        end
    end
endmodule
