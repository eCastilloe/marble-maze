// renderer: calcula el color de cada píxel según la casilla del laberinto
// (piso a cuadros, paredes con relieve, hoyos redondos, diamantes, meta gris si está
// cerrada y parpadeante si está abierta), encima dibuja la sombra y la canica.
// Capas finales:
//  - Barra de información (última fila, y = 448..479): score, diamantes, tiempo y meta.
//  - Con game_over: el laberinto se pixela (bloques de 8x8) y se oscurece para simular
//    un desenfoque, y encima va el cuadro con el resumen de la partida.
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
    input  wire [2:0] collected,
    input  wire [7:0] seconds_left,
    input  wire       text_on,         // este píxel es parte de una letra (text_layer)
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
    localparam [11:0] GOAL_ON   = 12'h0E0, GOAL_OFF   = 12'hFFF, GOAL_DARK = 12'h000;
    localparam [11:0] GOAL_LOCK_A = 12'h888, GOAL_LOCK_B = 12'h444;   // meta cerrada
    localparam [11:0] DIA_ON = 12'h0DF, DIA_OFF = 12'h345, DIA_SHINE = 12'hBFF;
    localparam [11:0] HUD_BG = 12'h223, HUD_LINE = 12'h668, HUD_TEXT = 12'hFD0;
    localparam [11:0] TIME_OK = 12'h0C0, TIME_LOW = 12'hE22, TIME_EMPTY = 12'h333;
    localparam TIME_LOW_SECS = 20;
    localparam [11:0] PANEL_BG = 12'h113, PANEL_EDGE = 12'hFD0, TEXT_WHITE = 12'hFFF;
    localparam [11:0] BUTTON_BG = 12'h052, BUTTON_EDGE = 12'h0E0;

    // Con game_over el laberinto se "pixela": las coordenadas se redondean a múltiplos de 8
    // y todo lo que se dibuja (piso, paredes, hoyos, canica) sale en bloques grandes.
    wire [9:0] px = game_over ? {pixel_x[9:3], 3'b000} : pixel_x;
    wire [9:0] py = game_over ? {pixel_y[9:3], 3'b000} : pixel_y;

    // Posición dentro de la casilla (0..31) y distancia² al centro
    wire [4:0]        local_x = px[4:0];
    wire [4:0]        local_y = py[4:0];
    wire signed [5:0] dx      = $signed({1'b0, local_x}) - 6'sd16;
    wire signed [5:0] dy      = $signed({1'b0, local_y}) - 6'sd16;
    wire [10:0]       dist2   = dx * dx + dy * dy;

    // Distancia del píxel al centro de la canica (solo importa si está cerca)
    wire signed [10:0] ball_dx   = {1'b0, px} - {1'b0, ball_x};
    wire signed [10:0] ball_dy   = {1'b0, py} - {1'b0, ball_y};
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
    // Aquí se usan las coordenadas reales (pixel_x, pixel_y): la barra nunca se pixela.
    wire [4:0] bar_y   = pixel_y[4:0];                      // 0..31 dentro de la barra
    wire in_hud = (pixel_y[8:5] == 4'd14);
    wire in_row = (bar_y >= 8) && (bar_y < 24);             // franja de 16 px donde van los dibujos

    // Diamantes: 3 rombos con centro en x = 190, 230 y 270 (y = 16 dentro de la barra)
    function [10:0] abs11;
        input signed [10:0] v;
        abs11 = v[10] ? -v : v;
    endfunction
    wire signed [10:0] hud_dy  = $signed({6'b0, bar_y}) - 11'sd16;
    wire signed [10:0] hud_dx0 = $signed({1'b0, pixel_x}) - 11'sd190;
    wire signed [10:0] hud_dx1 = $signed({1'b0, pixel_x}) - 11'sd230;
    wire signed [10:0] hud_dx2 = $signed({1'b0, pixel_x}) - 11'sd270;
    wire in_dia0 = (abs11(hud_dx0) + abs11(hud_dy)) < 12;
    wire in_dia1 = (abs11(hud_dx1) + abs11(hud_dy)) < 12;
    wire in_dia2 = (abs11(hud_dx2) + abs11(hud_dy)) < 12;

    // Tiempo: barra de 270 px (3 px por segundo, 90 s) que se va vaciando de derecha a izquierda
    wire [9:0] time_px  = {2'b00, seconds_left, 1'b0} + {2'b00, seconds_left};   // segundos x 3
    wire       in_bar   = in_row && (pixel_x >= 320) && (pixel_x < 590);
    wire [9:0] bar_x    = pixel_x - 10'd320;
    wire       bar_full = (bar_x < time_px);
    wire       time_low = (seconds_left < TIME_LOW_SECS);

    // Indicador de meta: gris si está cerrada, parpadea en verde si está abierta
    wire in_goal_box = in_row && (pixel_x >= 604) && (pixel_x < 628);

    // ---- Pantalla final ----
    // Cuadro del resumen (320x192 px, centrado en el laberinto) y botón de "jugar otra vez"
    wire in_panel  = game_over && (pixel_x >= 160) && (pixel_x < 480) && (pixel_y >= 128) && (pixel_y < 320);
    wire panel_edge = (pixel_x < 164) || (pixel_x >= 476) || (pixel_y < 132) || (pixel_y >= 316);
    wire in_button = (pixel_x >= 168) && (pixel_x < 472) && (pixel_y >= 248) && (pixel_y < 280);
    wire button_edge = (pixel_x < 171) || (pixel_x >= 469) || (pixel_y < 251) || (pixel_y >= 277);
    wire in_title  = (pixel_y[9:4] == 6'd9);                // fila del "GAME OVER"

    // Contador de cuadros para el parpadeo (~1 Hz)
    reg [5:0] frame_count;
    initial frame_count = 6'd0;
    always @(posedge clk)
        if (frame_tick) frame_count <= frame_count + 1'b1;
    wire blink = frame_count[5];

    // Color del píxel
    reg [11:0] floor_color;
    reg [11:0] color;
    always @(*) begin
        floor_color = (px[5] ^ py[5]) ? FLOOR_A : FLOOR_B;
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

        // Fin del juego: se oscurece el laberinto (cada color a la mitad)
        if (game_over)
            color = {1'b0, color[11:9], 1'b0, color[7:5], 1'b0, color[3:1]};

        // Barra de información: va encima del laberinto
        if (in_hud) begin
            color = HUD_BG;
            if (bar_y < 2)              color = HUD_LINE;
            if (in_dia0)                color = collected[0] ? DIA_ON : DIA_OFF;
            if (in_dia1)                color = collected[1] ? DIA_ON : DIA_OFF;
            if (in_dia2)                color = collected[2] ? DIA_ON : DIA_OFF;
            if (in_bar)                 color = bar_full ? (time_low ? TIME_LOW : TIME_OK) : TIME_EMPTY;
            if (in_goal_box)            color = goal_open ? (blink ? GOAL_ON : GOAL_OFF) : GOAL_LOCK_B;
            if (text_on)                color = HUD_TEXT;       // "SCORE 123"
        end

        // Resumen final: cuadro, botón y letras
        if (in_panel) begin
            color = panel_edge ? PANEL_EDGE : PANEL_BG;
            if (in_button)              color = button_edge ? BUTTON_EDGE : BUTTON_BG;
            if (text_on)                color = in_title ? HUD_TEXT : TEXT_WHITE;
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
