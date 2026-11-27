// ball_physics: movimiento de la canica con inercia, fricción y rebotes.
// Corre una vez por cuadro (frame_tick, al inicio del borrado vertical).
// Posición y velocidad en punto fijo con 6 bits fraccionarios (1 px = 64).
// Colisión con paredes por caja (AABB): se revisan las 4 esquinas de la canica
// en la posición candidata, primero en X y luego en Y, una esquina por ciclo.
// Al final del cuadro se consulta la casilla del centro de la canica:
//   - HOYO: si el centro queda dentro del círculo del hoyo, la canica reaparece.
//           Además 'hole_hit' da un pulso (se pierden los diamantes del nivel).
//   - META: solo cuenta si goal_open = 1 (ya se juntaron los diamantes). La canica
//           reaparece en el inicio y 'goal_hit' da un pulso (game_control lo usa
//           para sumar puntos y cambiar de nivel). Si la meta está cerrada es piso.
// Con freeze = 1 (fuera de la partida o en HIT) la canica se queda quieta.
// Con hard = 1 (SW[1], modo difícil) acelera el doble con la misma inclinación.
// Subsistema: Sensor y Control
module ball_physics (
    input  wire              clk,
    input  wire              frame_tick,
    input  wire              respawn,
    input  wire              freeze,
    input  wire              goal_open,
    input  wire              hard,         // modo difícil
    input  wire signed [9:0] tilt_x,
    input  wire signed [9:0] tilt_y,
    output wire        [4:0] query_tile_x,
    output wire        [3:0] query_tile_y,
    input  wire        [1:0] query_tile,
    output wire        [9:0] ball_x,
    output wire        [9:0] ball_y,
    output reg               goal_hit,
    output reg               hole_hit
);
    localparam WALL = 2'd1, HOLE = 2'd2, GOAL = 2'd3;  // mismos códigos que maze_rom
    localparam HOLE_R2 = 11 * 11;                      // mismo radio que el hoyo dibujado

    // punto fijo: los 6 bits de abajo son la fracción del pixel
    localparam FRAC           = 6;
    localparam BALL_R         = 8;                  // radio en px
    localparam [15:0] SPAWN_X = 48 << FRAC;         // centro de la casilla (1,1),
    localparam [15:0] SPAWN_Y = 48 << FRAC;         // ya en punto fijo
    localparam ACCEL_SHIFT    = 4;                  // aceleración = inclinación / 16
    localparam HARD_SHIFT     = 3;                  // modo difícil: inclinación / 8
    localparam FRICTION_SHIFT = 5;                  // pierde 1/32 de la velocidad por cuadro
    localparam MAX_SPEED      = 384;                // 6 px por cuadro

    localparam S_IDLE   = 4'd0, S_ACCEL   = 4'd1,
               S_LOAD_X = 4'd2, S_CHECK_X = 4'd3, S_MOVE_X = 4'd4,
               S_LOAD_Y = 4'd5, S_CHECK_Y = 4'd6, S_MOVE_Y = 4'd7,
               S_LOAD_C = 4'd8, S_CHECK_C = 4'd9;

    reg        [3:0]  state, next_state;
    reg        [15:0] pos_x, pos_y;
    reg signed [11:0] vel_x, vel_y;
    reg        [9:0]  test_x, test_y;   // centro (px enteros) que se está probando
    reg        [1:0]  corner;
    reg               hit;

    initial begin
        state = S_IDLE;
        pos_x = SPAWN_X;          pos_y = SPAWN_Y;
        vel_x = 12'sd0;           vel_y = 12'sd0;
        test_x = 10'd0;           test_y = 10'd0;
        corner = 2'd0;            hit = 1'b0;
        goal_hit = 1'b0;          hole_hit = 1'b0;
    end

    // Fricción (proporcional + 1 para que llegue a 0) y límite de velocidad
    function signed [11:0] apply_friction;
        input signed [12:0] v;
        reg [12:0] speed, drag;
        begin
            speed = v[12] ? -v : v;
            drag  = (speed >> FRICTION_SHIFT) + 1'b1;
            speed = (speed <= drag) ? 13'd0 : speed - drag;
            if (speed > MAX_SPEED) speed = MAX_SPEED;
            apply_friction = v[12] ? -speed : speed;
        end
    endfunction

    // Aceleración = inclinación escalada (más grande en modo difícil)
    wire signed [9:0] accel_x = hard ? (tilt_x >>> HARD_SHIFT) : (tilt_x >>> ACCEL_SHIFT);
    wire signed [9:0] accel_y = hard ? (tilt_y >>> HARD_SHIFT) : (tilt_y >>> ACCEL_SHIFT);

    // Nueva velocidad = velocidad + aceleración, con fricción
    wire signed [11:0] new_vel_x = apply_friction(vel_x + accel_x);
    wire signed [11:0] new_vel_y = apply_friction(vel_y + accel_y);

    // Posición candidata (la velocidad se extiende con signo a 16 bits)
    // se repite el bit de signo para poder sumar 12 bits con 16
    wire [15:0] cand_x = pos_x + {{4{vel_x[11]}}, vel_x};
    wire [15:0] cand_y = pos_y + {{4{vel_y[11]}}, vel_y};

    // Esquina a revisar: bit0 elige izquierda/derecha, bit1 arriba/abajo.
    // En S_CHECK_C se consulta el centro de la canica en lugar de una esquina.
    wire       at_center = (state == S_CHECK_C);
    wire [9:0] corner_x  = at_center ? test_x :
                           corner[0] ? test_x + BALL_R - 1 : test_x - BALL_R;
    wire [9:0] corner_y  = at_center ? test_y :
                           corner[1] ? test_y + BALL_R - 1 : test_y - BALL_R;
    // los bits de arriba ya son la casilla (es como dividir entre 32)
    assign query_tile_x = corner_x[9:5];
    assign query_tile_y = corner_y[8:5];
    wire   corner_hit   = (query_tile == WALL);

    // Distancia² del centro de la canica al centro de su casilla (para el hoyo)
    wire signed [5:0] hole_dx = $signed({1'b0, test_x[4:0]}) - 6'sd16;
    wire signed [5:0] hole_dy = $signed({1'b0, test_y[4:0]}) - 6'sd16;
    // se compara al cuadrado para no sacar raíz
    wire        [10:0] hole_d2 = hole_dx * hole_dx + hole_dy * hole_dy;
    wire   in_hole   = (query_tile == HOLE) && (hole_d2 < HOLE_R2);
    wire   in_goal   = (query_tile == GOAL) && goal_open;

    assign ball_x = pos_x[15:FRAC];
    assign ball_y = pos_y[15:FRAC];

    // Registro de estado
    always @(posedge clk)
        state <= respawn ? S_IDLE : next_state;

    // Siguiente estado
    always @(*) begin
        next_state = state;
        case (state)
            S_IDLE:    if (frame_tick && !freeze) next_state = S_ACCEL;  // solo avanza si se está jugando
            S_ACCEL:                         next_state = S_LOAD_X;
            S_LOAD_X:                        next_state = S_CHECK_X;
            S_CHECK_X: if (corner == 2'd3)   next_state = S_MOVE_X;
            S_MOVE_X:                        next_state = S_LOAD_Y;
            S_LOAD_Y:                        next_state = S_CHECK_Y;
            S_CHECK_Y: if (corner == 2'd3)   next_state = S_MOVE_Y;
            S_MOVE_Y:                        next_state = S_LOAD_C;
            S_LOAD_C:                        next_state = S_CHECK_C;
            default:                         next_state = S_IDLE;  // S_CHECK_C
        endcase
    end

    // Datos: velocidad, pruebas de esquinas y posición
    always @(posedge clk) begin
        goal_hit <= 1'b0;   // pulsos de un solo ciclo (se ponen en 1 en S_CHECK_C)
        hole_hit <= 1'b0;
        if (respawn) begin
            pos_x <= SPAWN_X;
            pos_y <= SPAWN_Y;
            vel_x <= 12'sd0;
            vel_y <= 12'sd0;
        end else begin
            case (state)
                S_ACCEL: begin
                    vel_x <= new_vel_x;
                    vel_y <= new_vel_y;
                end

                // Se prepara la prueba: X con la posición candidata, Y con la actual
                S_LOAD_X: begin
                    test_x <= cand_x[15:FRAC];
                    test_y <= pos_y[15:FRAC];
                    corner <= 2'd0;
                    hit    <= 1'b0;
                end

                S_LOAD_Y: begin
                    test_x <= pos_x[15:FRAC];
                    test_y <= cand_y[15:FRAC];
                    corner <= 2'd0;
                    hit    <= 1'b0;
                end

                // Una esquina por ciclo; basta una en pared para chocar
                S_CHECK_X, S_CHECK_Y: begin
                    // hit se va juntando con las 4 esquinas
                    hit    <= hit | corner_hit;
                    corner <= corner + 1'b1;
                end

                // Si chocó: no avanza y rebota con la mitad de velocidad
                S_MOVE_X:
                    if (hit) vel_x <= -(vel_x >>> 1);
                    else     pos_x <= cand_x;

                // igual que en X, pero ya con la X actualizada
                S_MOVE_Y:
                    if (hit) vel_y <= -(vel_y >>> 1);
                    else     pos_y <= cand_y;

                // Se prepara la consulta de la casilla bajo el centro de la canica
                S_LOAD_C: begin
                    test_x <= pos_x[15:FRAC];
                    test_y <= pos_y[15:FRAC];
                end

                // Hoyo o meta: la canica vuelve al inicio (en la meta además avisa)
                S_CHECK_C:
                    if (in_hole || in_goal) begin
                        pos_x    <= SPAWN_X;
                        pos_y    <= SPAWN_Y;
                        vel_x    <= 12'sd0;
                        vel_y    <= 12'sd0;
                        goal_hit <= in_goal;
                        hole_hit <= in_hole;
                    end

                default: ;
            endcase
        end
    end
endmodule
