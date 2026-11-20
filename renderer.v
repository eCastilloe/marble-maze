// renderer: calcula el color de cada píxel según la casilla del laberinto
// (piso a cuadros, paredes con relieve, hoyos redondos, diamantes, meta gris si está
// cerrada y parpadeante si está abierta), encima dibuja la sombra y la canica, y al final la
// barra de información (última fila, y = 448..479): nivel, diamantes, tiempo y meta.
// Registra color + sincronía en el mismo ciclo.
// Subsistema: Gráficos y VGA
module renderer (
    input  wire       clk,
    input  wire       pixel_en,
    input  wire [9:0] pixel_x,
    input  wire [9:0] pixel_y,
    input  wire       video_on,
    input  wire       hsync,
    input  wire       vsync,
    input  wire       frame_tick,
    input  wire [1:0] tile_type,
    input  wire [9:0] ball_x,
    input  wire [9:0] ball_y,
    input  wire       game_over,
    input  wire       diamond_here,    // esta casilla tiene un diamante sin recoger
    input  wire       goal_open,       // ya se juntaron los 3 diamantes
    input  wire [1:0] level,
    input  wire [2:0] collected,
    input  wire [7:0] seconds_left,
    output reg  [3:0] vga_r,
    output reg  [3:0] vga_g,
    output reg  [3:0] vga_b,
    output reg        vga_hs,
    output reg        vga_vs
);
    // Mismos códigos que maze_rom
    localparam FLOOR = 2'd0, WALL = 2'd1, HOLE = 2'd2, GOAL = 2'd3;

    localparam TILE_SIZE = 32;
    localparam BEVEL     = 3;
    localparam HOLE_R2   = 11 * 11;
    localparam RING_R2   = 14 * 14;

    localparam [11:0] FLOOR_A    = 12'hC96, FLOOR_B   = 12'hB85;
    localparam [11:0] WALL_BASE  = 12'h468, WALL_LIGHT = 12'h8AC, WALL_DARK = 12'h234;
    localparam [11:0] HOLE_COLOR = 12'h000, RING_COLOR = 12'h432;
    localparam [11:0] BALL_BODY  = 12'hBBC, BALL_EDGE  = 12'h778, BALL_SHINE = 12'hFFF;
    localparam [11:0] SHADOW     = 12'h432;
    localparam BALL_R2      = 8 * 8;
    localparam BALL_EDGE_R2 = 6 * 6;
    localparam SHINE_R2     = 2 * 2;
    localparam SHADOW_SHIFT = 3;
    localparam [11:0] OVER_FLOOR = 12'hC44;
    localparam [11:0] GOAL_ON   = 12'h0E0, GOAL_OFF   = 12'hFFF, GOAL_DARK = 12'h000;
    localparam [11:0] GOAL_LOCK_A = 12'h888, GOAL_LOCK_B = 12'h444;   // meta cerrada
    localparam [11:0] DIA_ON = 12'h0DF, DIA_OFF = 12'h345, DIA_SHINE = 12'hBFF;
    localparam [11:0] HUD_BG = 12'h223, HUD_LINE = 12'h668;
    localparam [11:0] LEVEL_ON = 12'hFD0, LEVEL_OFF = 12'h444;
    localparam [11:0] TIME_OK = 12'h0C0, TIME_LOW = 12'hE22, TIME_EMPTY = 12'h333;
    localparam TIME_LOW_SECS = 30;

    // Posición dentro de la casilla (0..31) y distancia² al centro
    wire [4:0]        local_x = pixel_x[4:0];
    wire [4:0]        local_y = pixel_y[4:0];
    wire signed [5:0] dx      = $signed({1'b0, local_x}) - 6'sd16;
    wire signed [5:0] dy      = $signed({1'b0, local_y}) - 6'sd16;
    wire [10:0]       dist2   = dx * dx + dy * dy;

    // Distancia del píxel al centro de la canica (solo importa si está cerca)
    wire signed [10:0] ball_dx   = {1'b0, pixel_x} - {1'b0, ball_x};
    wire signed [10:0] ball_dy   = {1'b0, pixel_y} - {1'b0, ball_y};
    wire               ball_near = (ball_dx > -16) && (ball_dx < 16) && (ball_dy > -16) && (ball_dy < 16);
    wire signed [5:0]  bx = ball_dx[5:0];
    wire signed [5:0]  by = ball_dy[5:0];
    wire signed [5:0]  sx = bx - SHADOW_SHIFT;
    wire signed [5:0]  sy = by - SHADOW_SHIFT;
    wire signed [5:0]  hx = bx + 3;
    wire signed [5:0]  hy = by + 3;
    wire [10:0] ball_d2   = bx * bx + by * by;
    wire [10:0] shadow_d2 = sx * sx + sy * sy;
    wire [10:0] shine_d2  = hx * hx + hy * hy;

    // Diamante dentro de la casilla: rombo = |dx| + |dy| menor a un radio
    wire [5:0] adx = dx[5] ? -dx : dx;
    wire [5:0] ady = dy[5] ? -dy : dy;
    wire [6:0] dia_dist = adx + ady;

    // ---- Barra de información (última fila de casillas) ----
    wire in_hud   = (pixel_y[8:5] == 4'd14);
    wire in_row   = (local_y >= 8) && (local_y < 24);     // franja de 16 px donde van los dibujos

    // Nivel: 3 cuadritos, se encienden hasta el nivel actual
    wire in_box0  = in_row && (pixel_x >= 16) && (pixel_x < 32);
    wire in_box1  = in_row && (pixel_x >= 40) && (pixel_x < 56);
    wire in_box2  = in_row && (pixel_x >= 64) && (pixel_x < 80);

    // Diamantes: 3 rombos con centro en x = 140, 180 y 220 (y = 16 dentro de la barra)
    function [10:0] abs11;
        input signed [10:0] v;
        abs11 = v[10] ? -v : v;
    endfunction
    wire signed [10:0] hud_dy = $signed({6'b0, local_y}) - 11'sd16;
    wire signed [10:0] hud_dx0 = $signed({1'b0, pixel_x}) - 11'sd140;
    wire signed [10:0] hud_dx1 = $signed({1'b0, pixel_x}) - 11'sd180;
    wire signed [10:0] hud_dx2 = $signed({1'b0, pixel_x}) - 11'sd220;
    wire in_dia0 = (abs11(hud_dx0) + abs11(hud_dy)) < 12;
    wire in_dia1 = (abs11(hud_dx1) + abs11(hud_dy)) < 12;
    wire in_dia2 = (abs11(hud_dx2) + abs11(hud_dy)) < 12;

    // Tiempo: barra de 300 px (2 px por segundo) que se va vaciando de derecha a izquierda
    wire       in_bar   = in_row && (pixel_x >= 280) && (pixel_x < 580);
    wire [9:0] bar_x    = pixel_x - 10'd280;
    wire       bar_full = (bar_x < {seconds_left, 1'b0});
    wire       time_low = (seconds_left < TIME_LOW_SECS);

    // Indicador de meta: gris si está cerrada, parpadea en verde si está abierta
    wire in_goal_box = in_row && (pixel_x >= 600) && (pixel_x < 624);

    // Contador de cuadros para el parpadeo (~1 Hz)
    reg [5:0] frame_count;
    initial frame_count = 6'd0;
    always @(posedge clk)
        if (frame_tick) frame_count <= frame_count + 1'b1;
    wire blink = frame_count[5];
    wire over_flash = game_over & frame_count[3];   // sin tiempo, el piso parpadea en rojo (~4 Hz)

    // Color de la casilla
    reg [11:0] floor_color;
    reg [11:0] color;
    always @(*) begin
        floor_color = over_flash ? OVER_FLOOR :
                      (pixel_x[5] ^ pixel_y[5]) ? FLOOR_A : FLOOR_B;
        color       = floor_color;
        case (tile_type)
            WALL:
                if (local_x < BEVEL || local_y < BEVEL)                           color = WALL_LIGHT;
                else if (local_x >= TILE_SIZE - BEVEL || local_y >= TILE_SIZE - BEVEL) color = WALL_DARK;
                else                                                              color = WALL_BASE;
            HOLE:
                if (dist2 < HOLE_R2)      color = HOLE_COLOR;
                else if (dist2 < RING_R2) color = RING_COLOR;
            GOAL:
                if (!goal_open)
                    color = (local_x[3] ^ local_y[3]) ? GOAL_LOCK_A : GOAL_LOCK_B;
                else
                    color = (local_x[3] ^ local_y[3]) ? (blink ? GOAL_ON : GOAL_OFF) : GOAL_DARK;
            default:
                color = floor_color;
        endcase

        // Diamante sin recoger: rombo con un brillo al centro
        if (diamond_here) begin
            if (dia_dist < 4)        color = DIA_SHINE;
            else if (dia_dist < 10)  color = DIA_ON;
        end

        // Capas de la canica: sombra debajo, luego cuerpo, borde y brillo
        if (ball_near) begin
            if (ball_d2 < BALL_R2) begin
                if (shine_d2 < SHINE_R2)          color = BALL_SHINE;
                else if (ball_d2 >= BALL_EDGE_R2) color = BALL_EDGE;
                else                              color = BALL_BODY;
            end else if (shadow_d2 < BALL_R2) begin
                color = SHADOW;
            end
        end

        // Barra de información: va al final para quedar encima de todo
        if (in_hud) begin
            color = HUD_BG;
            if (local_y < 2)            color = HUD_LINE;
            if (in_box0)                color = LEVEL_ON;
            if (in_box1)                color = (level >= 2'd1) ? LEVEL_ON : LEVEL_OFF;
            if (in_box2)                color = (level >= 2'd2) ? LEVEL_ON : LEVEL_OFF;
            if (in_dia0)                color = collected[0] ? DIA_ON : DIA_OFF;
            if (in_dia1)                color = collected[1] ? DIA_ON : DIA_OFF;
            if (in_dia2)                color = collected[2] ? DIA_ON : DIA_OFF;
            if (in_bar)                 color = bar_full ? (time_low ? TIME_LOW : TIME_OK) : TIME_EMPTY;
            if (in_goal_box)            color = goal_open ? (blink ? GOAL_ON : GOAL_OFF) : GOAL_LOCK_B;
        end
    end

    // Salidas registradas; negro fuera del área visible
    always @(posedge clk) begin
        if (pixel_en) begin
            {vga_r, vga_g, vga_b} <= video_on ? color : 12'h000;
            vga_hs <= hsync;
            vga_vs <= vsync;
        end
    end
endmodule
