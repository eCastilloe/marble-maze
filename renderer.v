// renderer: calcula el color de cada píxel según la casilla del laberinto
// (piso a cuadros, paredes con relieve, hoyos redondos, meta parpadeante),
// encima dibuja la sombra y la canica, y registra color + sincronía en el mismo ciclo.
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
    input  wire       won,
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
    localparam [11:0] WIN_FLOOR  = 12'h7C7;
    localparam [11:0] GOAL_ON   = 12'h0E0, GOAL_OFF   = 12'hFFF, GOAL_DARK = 12'h000;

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

    // Contador de cuadros para el parpadeo (~1 Hz)
    reg [5:0] frame_count;
    initial frame_count = 6'd0;
    always @(posedge clk)
        if (frame_tick) frame_count <= frame_count + 1'b1;
    wire blink = frame_count[5];
    wire win_flash = won & frame_count[3];   // al ganar, el piso parpadea (~4 Hz)

    // Color de la casilla
    reg [11:0] floor_color;
    reg [11:0] color;
    always @(*) begin
        floor_color = win_flash ? WIN_FLOOR :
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
                color = (local_x[3] ^ local_y[3]) ? (blink ? GOAL_ON : GOAL_OFF) : GOAL_DARK;
            default:
                color = floor_color;
        endcase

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
