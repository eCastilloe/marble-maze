// top: Top-Level. Solo instancias y cables.
// Etapa actual: canica con inercia en el laberinto (SW[8:7] elige nivel).
// Los hoyos regresan la canica al inicio; la meta la detiene (LEDR parpadean).
// HEX5-4 = DEVID (debe verse E5), HEX3-2 = X, HEX1-0 = Y. LEDR = nivel de burbuja.
// KEY[0] = tara + regresar la canica al inicio (también sale del estado de meta).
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
    wire key0_press;

    // Meta alcanzada y parpadeo (~3 Hz) de los LEDR al ganar
    wire        won;
    wire [9:0]  bubble_leds;
    reg  [23:0] blink_count;
    initial blink_count = 24'd0;
    always @(posedge MAX10_CLK1_50)
        blink_count <= blink_count + 1'b1;
    assign LEDR = won ? {10{blink_count[23]}} : bubble_leds;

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
        .level     (SW[8:7]),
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
        .won        (won),
        .vga_r     (VGA_R),
        .vga_g      (VGA_G),
        .vga_b      (VGA_B),
        .vga_hs     (VGA_HS),
        .vga_vs     (VGA_VS)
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
        .level     (SW[8:7]),
        .tile_x    (physics_tile_x),
        .tile_y    (physics_tile_y),
        .tile_type (physics_tile)
    );

    ball_physics u_ball_physics (
        .clk          (MAX10_CLK1_50),
        .frame_tick   (frame_tick),
        .respawn      (key0_press),
        .tilt_x       (tilt_x),
        .tilt_y       (tilt_y),
        .query_tile_x (physics_tile_x),
        .query_tile_y (physics_tile_y),
        .query_tile   (physics_tile),
        .ball_x       (ball_x),
        .ball_y       (ball_y),
        .won          (won)
    );

    hex_display u_hex_display (
        .value ({device_id, tilt_x[9:2], tilt_y[9:2]}),
        .hex0  (HEX0),
        .hex1  (HEX1),
        .hex2  (HEX2),
        .hex3  (HEX3),
        .hex4  (HEX4),
        .hex5  (HEX5)
    );
endmodule
