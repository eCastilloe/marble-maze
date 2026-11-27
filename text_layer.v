// text_layer: texto de la pantalla. Dice si el píxel actual es parte de una letra.
// La pantalla se divide en casillas de 16x16 px y cada letra (5x7 puntos, ampliada
// al doble: 10x14 px) ocupa una casilla.
//  - Barra de información (siempre): "SCORE 123" en la última fila.
//  - Pantalla de inicio: "MARBLE MAZE" y "PULSE KEY0 PARA INICIAR" (parpadea).
//  - Pantalla final (game_over o win): título ("GAME OVER" o "VICTORIA"), score,
//    niveles y cómo volver al inicio.
// La salida text_on va registrada para que la búsqueda de la letra no alargue el
// camino hacia el color: el píxel dura 2 ciclos de reloj, así que llega a tiempo.
// Subsistema: Gráficos y VGA
module text_layer (
    input  wire       clk,
    input  wire [9:0] pixel_x,
    input  wire [9:0] pixel_y,
    input  wire       game_over,
    input  wire       win,            // se completó el último nivel
    input  wire       start_screen,
    input  wire       blink,
    input  wire [3:0] score_h, score_t, score_u,   // score en decimal (centenas, decenas, unidades)
    input  wire [3:0] lvl_t, lvl_u,                // niveles superados (decenas, unidades)
    output reg        text_on
);
    // Textos de las pantallas (el primer carácter es el de más a la izquierda)
    localparam [8*11-1:0] GAME_NAME = "MARBLE MAZE";
    localparam [8*10-1:0] PRESS_KEY = "PULSE KEY0";
    localparam [8*12-1:0] TO_START  = "PARA INICIAR";
    localparam [8*9-1:0]  TITLE     = "GAME OVER";
    localparam [8*8-1:0]  WIN_TITLE = "VICTORIA";
    localparam [8*5-1:0]  SCORE     = "SCORE";
    localparam [8*6-1:0]  LEVEL     = "LEVELS";
    localparam [8*16-1:0] GO_BACK   = "KEY0 PARA VOLVER";

    // Casilla de 16x16 que se está dibujando
    wire [5:0] cx = pixel_x[9:4];    // columna 0..39
    wire [5:0] cy = pixel_y[9:4];    // fila 0..29

    // Barra de información: última fila de casillas del laberinto (y = 448..479),
    // las letras van en la franja y = 456..471
    wire       in_hud_text = (pixel_y[8:5] == 4'd14) && (pixel_y[4:0] >= 5'd8) && (pixel_y[4:0] < 5'd24);
    wire [4:0] hud_y       = pixel_y[4:0] - 5'd8;     // 0..15 dentro de la franja

    // Qué carácter toca en esta casilla
    reg [7:0] ch;
    always @(*) begin
        ch = " ";
        if (in_hud_text) begin
            // "SCORE" en las casillas 1..5, un espacio en la 6 y las 3 cifras en 7..9
            case (cx)
                6'd1: ch = "S";
                6'd2: ch = "C";
                6'd3: ch = "O";
                6'd4: ch = "R";
                6'd5: ch = "E";
                // "0" + número da el código ASCII de ese dígito
                6'd7: ch = "0" + score_h;
                6'd8: ch = "0" + score_t;
                6'd9: ch = "0" + score_u;
                default: ch = " ";
            endcase
        end else if (start_screen) begin
            case (cy)
                // igual que en maze_rom: la columna dice qué letra del texto toca
                6'd9:  if (cx >= 14 && cx <= 24)          ch = GAME_NAME[8*(24 - cx) +: 8];
                6'd13: if (blink && cx >= 15 && cx <= 24) ch = PRESS_KEY[8*(24 - cx) +: 8];
                6'd15: if (blink && cx >= 14 && cx <= 25) ch = TO_START[8*(25 - cx) +: 8];
                default: ch = " ";
            endcase
        end else if (game_over || win) begin
            case (cy)
                6'd9: begin
                    if (win && cx >= 16 && cx <= 23)        ch = WIN_TITLE[8*(23 - cx) +: 8];
                    if (!win && cx >= 15 && cx <= 23)       ch = TITLE[8*(23 - cx) +: 8];
                end
                6'd11: begin
                    if (cx >= 15 && cx <= 19) ch = SCORE[8*(19 - cx) +: 8];
                    if (cx == 21) ch = "0" + score_h;
                    if (cx == 22) ch = "0" + score_t;
                    if (cx == 23) ch = "0" + score_u;
                end
                6'd13: begin
                    if (cx >= 15 && cx <= 20) ch = LEVEL[8*(20 - cx) +: 8];
                    if (cx == 22) ch = "0" + lvl_t;
                    if (cx == 23) ch = "0" + lvl_u;
                end
                6'd16: if (blink && cx >= 12 && cx <= 27) ch = GO_BACK[8*(27 - cx) +: 8];
                default: ch = " ";
            endcase
        end
    end

    // Punto de la letra: fila y columna dentro de la casilla (cada punto mide 2x2 px)
    wire [2:0] glyph_row = in_hud_text ? hud_y[3:1] : pixel_y[3:1];
    wire [2:0] glyph_col = pixel_x[3:1];
    wire       glyph_on;

    font5x7 u_font (
        .ch  (ch),
        .row (glyph_row),
        .col (glyph_col),
        .on  (glyph_on)
    );

    // registrado para partir en dos el camino hacia el color
    always @(posedge clk)
        text_on <= glyph_on;
endmodule
