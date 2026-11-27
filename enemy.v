// enemy: un enemigo que patrulla. Se instancia una vez por cada enemigo.
//  - Va y viene en línea recta entre el punto A y el punto B (casillas de enemy_rom),
//    avanzando 'speed' píxeles en cada cuadro (frame_tick), o el doble con hard = 1
//    (SW[1], modo difícil). Al llegar a un extremo se da la vuelta.
//  - Al cambiar de nivel o con KEY[0] (restart) regresa al punto A.
//  - Con freeze = 1 (pantalla de inicio o fin del juego) se queda quieto.
//  - Choque con la canica por distancia (aritmética radial): si la distancia entre
//    los centros es menor a HIT_DIST, 'hit' da un pulso de un ciclo.
// Subsistema: Mecánicas e Integración
module enemy (
    input  wire       clk,
    input  wire       frame_tick,
    input  wire       restart,
    input  wire       freeze,
    input  wire [2:0] level,
    input  wire       on,               // el enemigo existe en este nivel
    input  wire [4:0] ax, bx,           // ruta en casillas (de enemy_rom)
    input  wire [3:0] ay, by,
    input  wire [1:0] speed,
    input  wire       hard,             // modo difícil: el doble de rápido
    input  wire [9:0] ball_x,
    input  wire [9:0] ball_y,
    output reg  [9:0] enemy_x,          // centro del enemigo en píxeles
    output reg  [9:0] enemy_y,
    output reg        hit
);
    localparam HIT_DIST = 20;                  // radio de la canica (8) + radio de la cara (~12)
    localparam HIT_R2   = HIT_DIST * HIT_DIST;

    // Centro de una casilla en píxeles: casilla x 32 + 16
    wire [9:0] a_x = {ax, 5'd16};
    wire [9:0] a_y = {1'b0, ay, 5'd16};
    wire [9:0] b_x = {bx, 5'd16};
    wire [9:0] b_y = {1'b0, by, 5'd16};

    reg       going_to_b;     // 1 = va hacia B, 0 = regresa hacia A
    reg [2:0] last_level;     // nivel del ciclo anterior (para detectar el cambio)
    reg       touching;       // la canica ya estaba tocando al enemigo

    initial begin
        enemy_x    = 10'd0;
        enemy_y    = 10'd0;
        going_to_b = 1'b1;
        last_level = 3'b111;  // no es un nivel válido: obliga a cargar el punto A al encender
        touching   = 1'b0;
        hit        = 1'b0;
    end

    // Punto al que se dirige
    wire [9:0] target_x = going_to_b ? b_x : a_x;
    wire [9:0] target_y = going_to_b ? b_y : a_y;
    wire       arrived  = (enemy_x == target_x) && (enemy_y == target_y);

    // Paso por cuadro: 1, 2 o 4 píxeles
    wire [2:0] step = hard ? {speed, 1'b0} : {1'b0, speed};

    // Distancia que falta en cada eje (siempre positiva)
    wire [9:0] gap_x = (enemy_x < target_x) ? target_x - enemy_x : enemy_x - target_x;
    wire [9:0] gap_y = (enemy_y < target_y) ? target_y - enemy_y : enemy_y - target_y;

    // Movimiento: un paso por cuadro hacia el destino (la ruta es recta, así que solo
    // cambia un eje). Si falta menos de un paso, llega directo al destino: así nunca se
    // pasa aunque SW[1] cambie a media ruta.
    always @(posedge clk) begin
        last_level <= level;
        if (restart || level != last_level) begin
            enemy_x    <= a_x;
            enemy_y    <= a_y;
            going_to_b <= 1'b1;
        end else if (frame_tick && !freeze) begin
            if (arrived) begin
                going_to_b <= ~going_to_b;            // se da la vuelta
            end else begin
                if (gap_x <= step)           enemy_x <= target_x;
                else if (enemy_x < target_x) enemy_x <= enemy_x + step;
                else                         enemy_x <= enemy_x - step;
                if (gap_y <= step)           enemy_y <= target_y;
                else if (enemy_y < target_y) enemy_y <= enemy_y + step;
                else                         enemy_y <= enemy_y - step;
            end
        end
    end

    // Choque radial: distancia² entre centros < HIT_DIST².
    // Primero se revisa que esté cerca en X y en Y, así los cuadrados son de pocos bits.
    wire signed [10:0] dx = {1'b0, ball_x} - {1'b0, enemy_x};
    wire signed [10:0] dy = {1'b0, ball_y} - {1'b0, enemy_y};
    wire               near = (dx > -HIT_DIST) && (dx < HIT_DIST) &&
                              (dy > -HIT_DIST) && (dy < HIT_DIST);
    wire signed [5:0]  sdx = dx[5:0];
    wire signed [5:0]  sdy = dy[5:0];
    wire        [10:0] dist2 = sdx * sdx + sdy * sdy;
    wire               contact = on && !freeze && near && (dist2 < HIT_R2);

    // Pulso solo al empezar el contacto
    always @(posedge clk) begin
        touching <= contact;
        hit      <= contact && !touching;
    end
endmodule
