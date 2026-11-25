// top: Top-Level. Solo instancias y cables.
// Etapa actual: partida de 1:30 min con 6 laberintos. Cada nivel tiene 3 diamantes; con los
// 3 se abre la meta, que suma puntos y cambia de nivel. Los hoyos regresan la canica al
// inicio y borran los diamantes del nivel.
// La última fila de la pantalla es la barra: score, diamantes, tiempo y estado de la meta.
// Al acabarse el tiempo se congela todo y sale el resumen (score y niveles) sobre el
// laberinto difuminado; KEY[1] empieza otra partida.
// HEX5-3 = tiempo (M SS), HEX2-0 = score. Con SW[0] arriba los HEX muestran
// depuración: DEVID (debe verse E5), X y Y del sensor.
// LEDR = nivel de burbuja (parpadean todos al terminar el tiempo).
// KEY[0] = tara + regresar la canica al inicio. KEY[1] = nueva partida.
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

    // Botones
    wire key0_press, key1_press;

    // Partida
    wire       goal_hit, hole_hit, game_over;
    wire [2:0] level;
    wire [6:0] levels_done;

    // Diamantes
    wire [2:0] collected;
    wire       all_collected, diamond_here;
    wire [7:0] seconds_left;
    wire [9:0] score;

    // Parpadeo (~3 Hz) de los LEDR al terminar el tiempo
    wire [9:0]  bubble_leds;
    reg  [23:0] blink_count;
    initial blink_count = 24'd0;
    always @(posedge MAX10_CLK1_50)
        blink_count <= blink_count + 1'b1;
    assign LEDR = game_over ? {10{blink_count[23]}} : bubble_leds;

    // Tiempo, score y niveles en decimal para los displays y la pantalla
    wire [3:0] time_min   = seconds_left / 60;
    wire [5:0] time_sec   = seconds_left % 60;
    wire [3:0] time_tens  = time_sec / 10;
    wire [3:0] time_units = time_sec % 10;

    // Score y niveles: se guardan en registros para que la división no alargue el camino
    // hacia el video (cambian muy lento, un ciclo de retraso no importa)
    reg [3:0] score_h, score_t, score_u;
    reg [3:0] lvl_t, lvl_u;
    always @(posedge MAX10_CLK1_50) begin
        score_h <= score / 100;
        score_t <= (score / 10) % 10;
        score_u <= score % 10;
        lvl_t   <= levels_done / 10;
        lvl_u   <= levels_done % 10;
    end
    wire [23:0] game_value = {time_min, time_tens, time_units, score_h, score_t, score_u};

    // Letras de la pantalla (SCORE de la barra y resumen final)
    wire text_on;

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
        .diamond_here (diamond_here),
        .goal_open  (all_collected),
        .collected  (collected),
        .seconds_left (seconds_left),
        .text_on    (text_on),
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
        .pressed     (),
        .press_pulse (key0_press)
    );

    debounce u_debounce_key1 (
        .clk         (MAX10_CLK1_50),
        .button_n    (KEY[1]),
        .pressed     (),
        .press_pulse (key1_press)
    );

    game_control u_game_control (
        .clk          (MAX10_CLK1_50),
        .restart      (key1_press),
        .goal_hit     (goal_hit),
        .level        (level),
        .seconds_left (seconds_left),
        .score        (score),
        .levels_done  (levels_done),
        .game_over    (game_over)
    );

    // Diamantes: se borran al empezar partida, al cambiar de nivel o al caer en un hoyo
    diamond_control u_diamond_control (
        .clk           (MAX10_CLK1_50),
        .clear         (key1_press | goal_hit | hole_hit),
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
        .respawn      (key0_press | key1_press),
        .freeze       (game_over),
        .goal_open    (all_collected),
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
