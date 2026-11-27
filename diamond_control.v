// diamond_control: lleva la cuenta de los diamantes recogidos en el nivel.
//  - Un diamante se recoge cuando el centro de la canica está en su casilla.
//  - clear (pulso) borra los 3: nueva partida, cambio de nivel, hoyo o enemigo.
//  - shuffle (pulso) elige un acomodo nuevo con 6 bits del LFSR (2 bits por diamante):
//    se da al empezar la partida y al pasar de nivel. Al chocar el acomodo no cambia.
//  - all_collected = 1 cuando ya se juntaron los 3 (se abre la meta).
//  - diamond_here dice si la casilla (pix_tile_x, pix_tile_y) tiene un diamante
//    sin recoger (lo usa el renderer para dibujarlo).
// Subsistema: Mecánicas e Integración
module diamond_control (
    input  wire       clk,
    input  wire       clear,
    input  wire       shuffle,
    input  wire [5:0] random,         // bits del LFSR
    input  wire [2:0] level,
    input  wire [9:0] ball_x,
    input  wire [9:0] ball_y,
    input  wire [4:0] pix_tile_x,
    input  wire [3:0] pix_tile_y,
    output reg  [2:0] collected,
    output wire       all_collected,
    output wire       diamond_here
);
    // Candidata elegida para cada diamante (se guarda hasta el siguiente shuffle)
    reg [1:0] pick0, pick1, pick2;
    initial begin
        pick0 = 2'd0;
        pick1 = 2'd0;
        pick2 = 2'd0;
    end

    always @(posedge clk) begin
        if (shuffle) begin
            pick0 <= random[1:0];
            pick1 <= random[3:2];
            pick2 <= random[5:4];
        end
    end

    // Posiciones de los diamantes del nivel actual
    wire [4:0] x0, x1, x2;
    wire [3:0] y0, y1, y2;
    diamond_rom u_diamond_rom (
        .level (level),
        .pick0 (pick0),
        .pick1 (pick1),
        .pick2 (pick2),
        .x0 (x0), .y0 (y0),
        .x1 (x1), .y1 (y1),
        .x2 (x2), .y2 (y2)
    );

    // Casilla donde está el centro de la canica
    wire [4:0] ball_tile_x = ball_x[9:5];
    wire [3:0] ball_tile_y = ball_y[8:5];

    initial collected = 3'b000;

    always @(posedge clk) begin
        if (clear) begin
            collected <= 3'b000;
        end else begin
            if (ball_tile_x == x0 && ball_tile_y == y0) collected[0] <= 1'b1;
            if (ball_tile_x == x1 && ball_tile_y == y1) collected[1] <= 1'b1;
            if (ball_tile_x == x2 && ball_tile_y == y2) collected[2] <= 1'b1;
        end
    end

    assign all_collected = (collected == 3'b111);

    // ¿La casilla que se está dibujando tiene un diamante sin recoger?
    assign diamond_here =
        (!collected[0] && pix_tile_x == x0 && pix_tile_y == y0) ||
        (!collected[1] && pix_tile_x == x1 && pix_tile_y == y1) ||
        (!collected[2] && pix_tile_x == x2 && pix_tile_y == y2);
endmodule
