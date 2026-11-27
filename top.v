// top: Top-Level. Solo instancias y cables.
// Etapa actual: partida de 2:00 min y 3 vidas con 6 laberintos. Cada nivel tiene 3 diamantes
// en lugares elegidos al azar con el LFSR (64 acomodos por nivel); con los 3 se abre la meta, que suma puntos y pasa al siguiente nivel; la meta del nivel 6
// gana la partida (pantalla de victoria).
// Enemigos: 1 o 2 por nivel (la cara del profe) patrullan pasillos.
// Choque (hoyo o enemigo): estado HIT, la pantalla parpadea en rojo 0.5 s, la canica
// regresa a la salida, se pierden los diamantes del nivel y se pierde una vida.
// Sin vidas (después del destello) o sin tiempo: GAME OVER.
// La última fila de la pantalla es la barra: score, diamantes, tiempo, vidas y estado de la meta.
// Al encender sale la pantalla de inicio ("MARBLE MAZE"); KEY[0] empieza la partida.
// Al perder (GAME OVER) o al ganar (VICTORIA) se congela todo y sale el
// resumen (score y niveles) sobre el laberinto difuminado; KEY[0] regresa al inicio.
// HEX5-3 = tiempo (M SS), HEX2-0 = score. Con SW[0] arriba los HEX muestran
// depuración: DEVID (debe verse E5), inclinación X y Y (ya con tara y filtro).
// SW[1] arriba = modo difícil: la canica acelera el doble y los enemigos van al doble.
// LEDR = nivel de burbuja; todos encendidos durante un choque; parpadean al terminar.
// KEY[0] = único botón del juego: en la pantalla de inicio empieza la partida; a media
// partida o en el resumen regresa a la pantalla de inicio. Cada vez también hace la tara,
// regresa la canica a la salida y borra los diamantes. KEY[1] no se usa.
// Subsistema: Mecánicas e Integración
module top (
    input  wire       MAX10_CLK1_50,
    input  wire [1:0] KEY,
    input  wire [9:0] SW,
    output wire [9:0] LEDR,
    output wire [7:0] HEX0,
    output wire [7:0] HEX1,
    output wire [7:0] HEX2,
    output wire [7:0] HEX3,
    output wire [7:0] HEX4,
    output wire [7:0] HEX5,
    output wire [3:0] VGA_R,
    output wire [3:0] VGA_G,
    output wire [3:0] VGA_B,
    output wire       VGA_HS,
    output wire       VGA_VS,
    output wire       GSENSOR_CS_N,
    output wire       GSENSOR_SCLK,
    output wire       GSENSOR_SDI,
    input  wire       GSENSOR_SDO
);
    // VGA
    wire       pixel_en, video_on, hsync, vsync, frame_tick;
    wire [9:0] pixel_x, pixel_y;
    wire [1:0] tile_type;

    // Canica
    wire [9:0] ball_x, ball_y;
    wire [4:0] physics_tile_x;
    wire [3:0] physics_tile_y;
    wire [1:0] physics_tile;

    // Sensor
    wire               sample_valid;
    wire        [7:0]  device_id;
    wire signed [15:0] accel_x, accel_y;
    wire signed [9:0]  tilt_x, tilt_y;

    // Botones y switches
    wire key0_press;

    // SW[1] (modo difícil) pasa por dos flip-flops para sincronizarlo con el reloj
    reg [1:0] hard_sync;
    initial hard_sync = 2'b00;
    always @(posedge MAX10_CLK1_50)
        hard_sync <= {hard_sync[0], SW[1]};
    wire hard_mode = hard_sync[1];

    // Número pseudoaleatorio (LFSR)
    wire [15:0] random;

    // Partida
    wire       goal_hit, hole_hit, game_over, start_screen, playing, hit_flash, win;
    wire [2:0] level;
    wire [6:0] levels_done;
    wire [1:0] lives;

    // Diamantes
    wire [2:0] collected;
    wire       all_collected, diamond_here;
    wire [7:0] seconds_left;
    wire [9:0] score;

    // LEDR: parpadeo (~3 Hz) al terminar la partida, todos encendidos durante un choque
    wire [9:0]  bubble_leds;
    reg  [23:0] blink_count;
    initial blink_count = 24'd0;
    always @(posedge MAX10_CLK1_50)
        blink_count <= blink_count + 1'b1;
    assign LEDR = (game_over | win) ? {10{blink_count[23]}} :
                  hit_flash         ? 10'h3FF : bubble_leds;

    // Tiempo, score y niveles en decimal para los displays y la pantalla.
    // Se guardan en registros para que la división no alargue el camino hacia el video
    // (cambian muy lento, un ciclo de retraso no importa)
    reg [3:0] time_min, time_tens, time_units;
    reg [3:0] score_h, score_t, score_u;
    reg [3:0] lvl_t, lvl_u;
    always @(posedge MAX10_CLK1_50) begin
        time_min   <= seconds_left / 60;
        time_tens  <= (seconds_left % 60) / 10;
        time_units <= seconds_left % 10;
        score_h <= score / 100;
        score_t <= (score / 10) % 10;
        score_u <= score % 10;
        lvl_t   <= levels_done / 10;
        lvl_u   <= levels_done % 10;
    end
    wire [23:0] game_value = {time_min, time_tens, time_units, score_h, score_t, score_u};

    // Letras de la pantalla (SCORE de la barra y resumen final)
    wire text_on;

    // Enemigos: rutas del nivel, posición de cada uno y choques
    wire [4:0] enemy0_ax, enemy0_bx, enemy1_ax, enemy1_bx;
    wire [3:0] enemy0_ay, enemy0_by, enemy1_ay, enemy1_by;
    wire [1:0] enemy_speed;
    wire [9:0] enemy0_x, enemy0_y, enemy1_x, enemy1_y;
    wire       enemy0_on, enemy1_on, enemy0_hit, enemy1_hit;
    wire       enemy_hit = enemy0_hit | enemy1_hit;
    wire       crash     = hole_hit | enemy_hit;

    vga_sync u_vga_sync (
        .clk        (MAX10_CLK1_50),
        .pixel_en   (pixel_en),
        .pixel_x    (pixel_x),
        .pixel_y    (pixel_y),
        .video_on   (video_on),
        .hsync      (hsync),
        .vsync      (vsync),
        .frame_tick (frame_tick)
    );

    maze_rom u_maze_rom (
        .level     (level),
        .tile_x    (pixel_x[9:5]),
        .tile_y    (pixel_y[8:5]),
        .tile_type (tile_type)
    );

    renderer u_renderer (
        .clk        (MAX10_CLK1_50),
        .pixel_en   (pixel_en),
        .pixel_x    (pixel_x),
        .pixel_y    (pixel_y),
        .video_on   (video_on),
        .hsync      (hsync),
        .vsync      (vsync),
        .frame_tick (frame_tick),
        .tile_type  (tile_type),
        .ball_x     (ball_x),
        .ball_y     (ball_y),
        .game_over  (game_over),
        .win        (win),
        .hit_flash  (hit_flash),
        .start_screen (start_screen),
        .diamond_here (diamond_here),
        .goal_open  (all_collected),
        .collected  (collected),
        .seconds_left (seconds_left),
        .lives      (lives),
        .text_on    (text_on),
        .enemy0_x   (enemy0_x),
        .enemy0_y   (enemy0_y),
        .enemy0_on  (enemy0_on),
        .enemy1_x   (enemy1_x),
        .enemy1_y   (enemy1_y),
        .enemy1_on  (enemy1_on),
        .vga_r      (VGA_R),
        .vga_g      (VGA_G),
        .vga_b      (VGA_B),
        .vga_hs     (VGA_HS),
        .vga_vs     (VGA_VS)
    );

    text_layer u_text_layer (
        .clk       (MAX10_CLK1_50),
        .pixel_x   (pixel_x),
        .pixel_y   (pixel_y),
        .game_over (game_over),
        .win       (win),
        .start_screen (start_screen),
        .blink     (blink_count[23]),
        .score_h   (score_h),
        .score_t   (score_t),
        .score_u   (score_u),
        .lvl_t     (lvl_t),
        .lvl_u     (lvl_u),
        .text_on   (text_on)
    );

    adxl345_spi u_adxl345_spi (
        .clk          (MAX10_CLK1_50),
        .spi_cs_n     (GSENSOR_CS_N),
        .spi_sclk     (GSENSOR_SCLK),
        .spi_mosi     (GSENSOR_SDI),
        .spi_miso     (GSENSOR_SDO),
        .device_id    (device_id),
        .accel_x      (accel_x),
        .accel_y      (accel_y),
        .sample_valid (sample_valid)
    );

    debounce u_debounce_key0 (
        .clk         (MAX10_CLK1_50),
        .button_n    (KEY[0]),
        .press_pulse (key0_press)
    );

    game_control u_game_control (
        .clk          (MAX10_CLK1_50),
        .button       (key0_press),
        .goal_hit     (goal_hit),
        .level        (level),
        .seconds_left (seconds_left),
        .score        (score),
        .levels_done  (levels_done),
        .lives        (lives),
        .crash        (crash),
        .start_screen (start_screen),
        .playing      (playing),
        .hit_flash    (hit_flash),
        .game_over    (game_over),
        .win          (win)
    );

    lfsr u_lfsr (
        .clk   (MAX10_CLK1_50),
        .value (random)
    );

    // Diamantes: se borran con KEY[0], al cambiar de nivel, al caer en un hoyo o al
    // chocar con un enemigo. Se acomodan al azar al empezar la partida y en cada nivel.
    diamond_control u_diamond_control (
        .clk           (MAX10_CLK1_50),
        .clear         (key0_press | goal_hit | crash),
        .shuffle       (key0_press | goal_hit),
        .random        (random[5:0]),
        .level         (level),
        .ball_x        (ball_x),
        .ball_y        (ball_y),
        .pix_tile_x    (pixel_x[9:5]),
        .pix_tile_y    (pixel_y[8:5]),
        .collected     (collected),
        .all_collected (all_collected),
        .diamond_here  (diamond_here)
    );

    tilt_control u_tilt_control (
        .clk          (MAX10_CLK1_50),
        .tare         (key0_press),
        .sample_valid (sample_valid),
        .accel_x_raw  (accel_x),
        .accel_y_raw  (accel_y),
        .tilt_x       (tilt_x),
        .tilt_y       (tilt_y),
        .level_leds   (bubble_leds)
    );

    // Segunda copia del mapa: la física la consulta sin estorbar al dibujo
    maze_rom u_maze_rom_physics (
        .level     (level),
        .tile_x    (physics_tile_x),
        .tile_y    (physics_tile_y),
        .tile_type (physics_tile)
    );

    ball_physics u_ball_physics (
        .clk          (MAX10_CLK1_50),
        .frame_tick   (frame_tick),
        .respawn      (key0_press | enemy_hit),     // KEY[0] o choque con un enemigo
        .freeze       (~playing),                   // quieta fuera de la partida y en HIT
        .goal_open    (all_collected),
        .hard         (hard_mode),
        .tilt_x       (tilt_x),
        .tilt_y       (tilt_y),
        .query_tile_x (physics_tile_x),
        .query_tile_y (physics_tile_y),
        .query_tile   (physics_tile),
        .ball_x       (ball_x),
        .ball_y       (ball_y),
        .goal_hit     (goal_hit),
        .hole_hit     (hole_hit)
    );

    enemy_rom u_enemy_rom (
        .level (level),
        .on0   (enemy0_on), .on1 (enemy1_on),
        .ax0   (enemy0_ax), .ay0 (enemy0_ay), .bx0 (enemy0_bx), .by0 (enemy0_by),
        .ax1   (enemy1_ax), .ay1 (enemy1_ay), .bx1 (enemy1_bx), .by1 (enemy1_by),
        .speed (enemy_speed)
    );

    enemy u_enemy0 (
        .clk        (MAX10_CLK1_50),
        .frame_tick (frame_tick),
        .restart    (key0_press),
        .freeze     (~playing),
        .level      (level),
        .on         (enemy0_on),
        .ax         (enemy0_ax),
        .ay         (enemy0_ay),
        .bx         (enemy0_bx),
        .by         (enemy0_by),
        .speed      (enemy_speed),
        .hard       (hard_mode),
        .ball_x     (ball_x),
        .ball_y     (ball_y),
        .enemy_x    (enemy0_x),
        .enemy_y    (enemy0_y),
        .hit        (enemy0_hit)
    );

    enemy u_enemy1 (
        .clk        (MAX10_CLK1_50),
        .frame_tick (frame_tick),
        .restart    (key0_press),
        .freeze     (~playing),
        .level      (level),
        .on         (enemy1_on),
        .ax         (enemy1_ax),
        .ay         (enemy1_ay),
        .bx         (enemy1_bx),
        .by         (enemy1_by),
        .speed      (enemy_speed),
        .hard       (hard_mode),
        .ball_x     (ball_x),
        .ball_y     (ball_y),
        .enemy_x    (enemy1_x),
        .enemy_y    (enemy1_y),
        .hit        (enemy1_hit)
    );

    hex_display u_hex_display (
        .value (SW[0] ? {device_id, tilt_x[9:2], tilt_y[9:2]} : game_value),
        .hex0  (HEX0),
        .hex1  (HEX1),
        .hex2  (HEX2),
        .hex3  (HEX3),
        .hex4  (HEX4),
        .hex5  (HEX5)
    );
endmodule
