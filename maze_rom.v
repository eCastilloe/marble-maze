// maze_rom: mapas de los 6 niveles (20x15 casillas de 32x32 px).
// La última fila (14) es pared y en pantalla la tapa la barra de información.
// Cada fila se escribe como texto: '#' pared, 'O' hoyo, 'G' meta, '.' o 'S' piso.
// Salida combinacional: tipo de la casilla (tile_x, tile_y) del nivel pedido.
// Subsistema: Gráficos y VGA
module maze_rom (
    input  wire [2:0] level,
    input  wire [4:0] tile_x,
    input  wire [3:0] tile_y,
    output reg  [1:0] tile_type
);
    localparam FLOOR = 2'd0, WALL = 2'd1, HOLE = 2'd2, GOAL = 2'd3;
    localparam MAP_W = 20;

    reg [8*MAP_W-1:0] row;
    reg [7:0]         map_char;

    always @(*) begin
        // Fila del mapa
        case (level)
            3'd0, 3'd6, 3'd7: case (tile_y)
                4'd0:  row = "####################";
                4'd1:  row = "#S.....#...........#";
                4'd2:  row = "#......#....O......#";
                4'd3:  row = "#..##..#..####..#..#";
                4'd4:  row = "#..#...#.....#..#..#";
                4'd5:  row = "#..#..####...#..#..#";
                4'd6:  row = "#..#.........#..O..#";
                4'd7:  row = "#..######..###..#..#";
                4'd8:  row = "#.......#.......#..#";
                4'd9:  row = "#..O....#..O....#..#";
                4'd10: row = "####..###..######..#";
                4'd11: row = "#.....#.........#..#";
                4'd12: row = "#..O..#..####...#..#";
                4'd13: row = "#.....#.....#.....G#";
                4'd14: row = "####################";
                default: row = {MAP_W{"#"}};
            endcase
            3'd1: case (tile_y)
                4'd0:  row = "####################";
                4'd1:  row = "#S..#......O.......#";
                4'd2:  row = "#...#..###...####..#";
                4'd3:  row = "#...#..#.....#..O..#";
                4'd4:  row = "#..O#..#..O..#.....#";
                4'd5:  row = "#...#..#######..####";
                4'd6:  row = "#......#........#..#";
                4'd7:  row = "######.#..O..#..#..#";
                4'd8:  row = "#......#.....#.....#";
                4'd9:  row = "#..#####..####..O..#";
                4'd10: row = "#..#.....O...#.....#";
                4'd11: row = "#..#..####...###..##";
                4'd12: row = "#..O..#...........G#";
                4'd13: row = "#.....#..O....O....#";
                4'd14: row = "####################";
                default: row = {MAP_W{"#"}};
            endcase
            3'd2: case (tile_y)
                4'd0:  row = "####################";
                4'd1:  row = "#S.O.......O.....O.#";
                4'd2:  row = "#..#..###.....##...#";
                4'd3:  row = "#..#....#..O..#..O.#";
                4'd4:  row = "#O.####.#.....#....#";
                4'd5:  row = "#.......#####.#.####";
                4'd6:  row = "###.O.......#.#....#";
                4'd7:  row = "#.....###.O.#.##O..#";
                4'd8:  row = "#..O..#.....#......#";
                4'd9:  row = "#.....#..####..O####";
                4'd10: row = "####..#.....#......#";
                4'd11: row = "#.....O..O..#####..#";
                4'd12: row = "#..#######.....O#..#";
                4'd13: row = "#..........O.....OG#";
                4'd14: row = "####################";
                default: row = {MAP_W{"#"}};
            endcase
            3'd3: case (tile_y)
                4'd0:   row = "####################";
                4'd1:   row = "#S....O....#.......#";
                4'd2:   row = "#..........#..###..#";
                4'd3:   row = "#..####....#..#O...#";
                4'd4:   row = "#..#..#..###..#....#";
                4'd5:   row = "#..#..#..#....#..###";
                4'd6:   row = "#..#..O..#..###....#";
                4'd7:   row = "#.....####......O..#";
                4'd8:   row = "####..#....#####...#";
                4'd9:   row = "#.....#..O.#.......#";
                4'd10:  row = "#..####..###..####.#";
                4'd11:  row = "#.....O........#...#";
                4'd12:  row = "#..##..####..#.#.O.#";
                4'd13:  row = "#..##........#...G.#";
                4'd14:  row = "####################";
                default: row = {MAP_W{"#"}};
            endcase
            3'd4: case (tile_y)
                4'd0:   row = "####################";
                4'd1:   row = "#S..#.....#........#";
                4'd2:   row = "#...#.....#..O.....#";
                4'd3:   row = "#...#..O..#........#";
                4'd4:   row = "#.........#####..###";
                4'd5:   row = "#.###.###.......#..#";
                4'd6:   row = "#.#O..#.O.......#..#";
                4'd7:   row = "#.#...#.....###.#..#";
                4'd8:   row = "#.#####..O..#...#..#";
                4'd9:   row = "#.......#...#......#";
                4'd10:  row = "###.###.#..##..#####";
                4'd11:  row = "#...#.....O....#...#";
                4'd12:  row = "#.O.#..####..#.#.#.#";
                4'd13:  row = "#...#........#...#G#";
                4'd14:  row = "####################";
                default: row = {MAP_W{"#"}};
            endcase
            3'd5: case (tile_y)
                4'd0:   row = "####################";
                4'd1:   row = "#S.O...#........O..#";
                4'd2:   row = "#..#...#..####.....#";
                4'd3:   row = "#..#.O.#..#........#";
                4'd4:   row = "#..#...#..#..O.###.#";
                4'd5:   row = "#..###.####..#...#.#";
                4'd6:   row = "#........O...#.O.#.#";
                4'd7:   row = "####.####..###...#.#";
                4'd8:   row = "#....#.....O.....#.#";
                4'd9:   row = "#.O..#..#####.####.#";
                4'd10:  row = "#....#..#.......#..#";
                4'd11:  row = "#.####O.#.#####.#.O#";
                4'd12:  row = "#.......#...O...#..#";
                4'd13:  row = "#..O..###......O..G#";
                4'd14:  row = "####################";
                default: row = {MAP_W{"#"}};
            endcase
        endcase

        // Carácter de la columna (el primer carácter del texto es la columna 0)
        // cada letra son 8 bits (+: 8); se resta porque la columna 0 es la de la izquierda
        map_char = (tile_x < MAP_W) ? row[8*(MAP_W-1-tile_x) +: 8] : "#";

        // Carácter -> tipo de casilla
        case (map_char)
            "#":     tile_type = WALL;
            "O":     tile_type = HOLE;
            "G":     tile_type = GOAL;
            default: tile_type = FLOOR;
        endcase
    end
endmodule
