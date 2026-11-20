// ball_physics: movimiento de la canica con inercia, fricción y rebotes.
// Corre una vez por cuadro (frame_tick, al inicio del borrado vertical).
// Posición y velocidad en punto fijo con 6 bits fraccionarios (1 px = 64).
// Colisión con paredes por caja (AABB): se revisan las 4 esquinas de la canica
// en la posición candidata, primero en X y luego en Y, una esquina por ciclo.
// Subsistema: Sensor y Control
module ball_physics (
    input  wire              clk,
    input  wire              frame_tick,
    input  wire              respawn,
	 input  wire        [1:0] level,
    input  wire signed [9:0] tilt_x,
    input  wire signed [9:0] tilt_y,
    output wire        [4:0] query_tile_x,
    output wire        [3:0] query_tile_y,
    input  wire        [1:0] query_tile,
    output wire        [9:0] ball_x,
    output wire        [9:0] ball_y
);
    localparam WALL = 2'd1;  // mismo código que maze_rom

    localparam FRAC           = 6;
    localparam BALL_R         = 8;                  // radio en px
    localparam SPAWN_X        = 48, SPAWN_Y = 48;   // centro de la casilla (1,1)
    localparam ACCEL_SHIFT    = 4;                  // aceleración = inclinación / 16
    localparam FRICTION_SHIFT = 5;                  // pierde 1/32 de la velocidad por cuadro
    localparam MAX_SPEED      = 384;                // 6 px por cuadro

    localparam S_IDLE   = 3'd0, S_ACCEL   = 3'd1,
               S_LOAD_X = 3'd2, S_CHECK_X = 3'd3, S_MOVE_X = 3'd4,
               S_LOAD_Y = 3'd5, S_CHECK_Y = 3'd6, S_MOVE_Y = 3'd7;

    reg        [2:0]  state, next_state;
    reg        [15:0] pos_x, pos_y;
    reg signed [11:0] vel_x, vel_y;
    reg        [9:0]  test_x, test_y;   // centro (px enteros) que se está probando
    reg        [1:0]  corner;
    reg               hit;

    initial begin
        state = S_IDLE;
        pos_x = SPAWN_X << FRAC;  pos_y = SPAWN_Y << FRAC;
        vel_x = 12'sd0;           vel_y = 12'sd0;
        test_x = 10'd0;           test_y = 10'd0;
        corner = 2'd0;            hit = 1'b0;
    end
	 
	     // Detecta cambio de mapa: si el nivel es distinto al del ciclo anterior
    reg [1:0] last_level;
    initial last_level = 2'd0;
    always @(posedge clk) last_level <= level;
    wire level_changed = (level != last_level);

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

    // Nueva velocidad = velocidad + inclinación escalada, con fricción
    wire signed [11:0] new_vel_x = apply_friction(vel_x + (tilt_x >>> ACCEL_SHIFT));
    wire signed [11:0] new_vel_y = apply_friction(vel_y + (tilt_y >>> ACCEL_SHIFT));

    // Posición candidata (la velocidad se extiende con signo a 16 bits)
    wire [15:0] cand_x = pos_x + {{4{vel_x[11]}}, vel_x};
    wire [15:0] cand_y = pos_y + {{4{vel_y[11]}}, vel_y};

    // Esquina a revisar: bit0 elige izquierda/derecha, bit1 arriba/abajo
    wire [9:0] corner_x = corner[0] ? test_x + BALL_R - 1 : test_x - BALL_R;
    wire [9:0] corner_y = corner[1] ? test_y + BALL_R - 1 : test_y - BALL_R;
    assign query_tile_x = corner_x[9:5];
    assign query_tile_y = corner_y[8:5];
    wire   corner_hit   = (query_tile == WALL);

    assign ball_x = pos_x[15:FRAC];
    assign ball_y = pos_y[15:FRAC];

    // Registro de estado
    always @(posedge clk)
        state <= (respawn || level_changed) ? S_IDLE : next_state;

    // Siguiente estado
    always @(*) begin
        next_state = state;
        case (state)
            S_IDLE:    if (frame_tick)       next_state = S_ACCEL;
            S_ACCEL:                         next_state = S_LOAD_X;
            S_LOAD_X:                        next_state = S_CHECK_X;
            S_CHECK_X: if (corner == 2'd3)   next_state = S_MOVE_X;
            S_MOVE_X:                        next_state = S_LOAD_Y;
            S_LOAD_Y:                        next_state = S_CHECK_Y;
            S_CHECK_Y: if (corner == 2'd3)   next_state = S_MOVE_Y;
            default:                         next_state = S_IDLE;
        endcase
    end

    // Datos: velocidad, pruebas de esquinas y posición
    always @(posedge clk) begin
        if (respawn || level_changed) begin
            pos_x <= SPAWN_X << FRAC;
            pos_y <= SPAWN_Y << FRAC;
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
                    hit    <= hit | corner_hit;
                    corner <= corner + 1'b1;
                end

                // Si chocó: no avanza y rebota con la mitad de velocidad
                S_MOVE_X:
                    if (hit) vel_x <= -(vel_x >>> 1);
                    else     pos_x <= cand_x;

                S_MOVE_Y:
                    if (hit) vel_y <= -(vel_y >>> 1);
                    else     pos_y <= cand_y;

                default: ;
            endcase
        end
    end
endmodule
