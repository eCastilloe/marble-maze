// enemy_sprite: imagen del enemigo (la cara del profe), 32x32 píxeles.
// La imagen se guarda como texto, igual que los mapas de maze_rom: 32 filas de 32
// caracteres, y cada carácter es el color de un píxel:
//   '.' transparente (fuera del círculo se ve el laberinto)
//   '1'..'9', 'A', 'B' tonos de la cara (de claro a oscuro), 'R' borde rojo de enemigo
// Quartus la convierte en una tabla (ROM) hecha con lógica.
// La salida está registrada: el color sale un ciclo después de pedir el píxel. Como cada
// píxel dura 2 ciclos de reloj, llega a tiempo al renderer (igual que text_layer).
// Subsistema: Gráficos y VGA
module enemy_sprite (
    input  wire        clk,
    input  wire [4:0]  x,          // columna dentro de la imagen (0..31)
    input  wire [4:0]  y,          // fila dentro de la imagen (0..31)
    output reg  [11:0] color,
    output reg         opaque      // 1 = este punto de la imagen se dibuja
);
    localparam IMG_W = 32;

    reg [8*IMG_W-1:0] row;          // fila de la imagen como texto
    reg [7:0]         pixel_char;   // carácter del píxel pedido
    reg [11:0]        pixel_color;

    always @(*) begin
        // Fila de la imagen
        case (y)
            5'd0:  row = "............RRRRRRRR............";
            5'd1:  row = ".........RRRRRRRRRRRRRR.........";
            5'd2:  row = ".......RRRRRBBABBABBRRRRR.......";
            5'd3:  row = "......RRRAABBBBBAAAABABRRR......";
            5'd4:  row = ".....RRRBAABBBBBBBBBBAABRRR.....";
            5'd5:  row = "....RRABBABBBBBBBBBBBBBBBBRR....";
            5'd6:  row = "...RR9BBBBABBBBBBBABBBBBBBBRR...";
            5'd7:  row = "..RRRABBBBBA9877766689ABBBBRRR..";
            5'd8:  row = "..RR9BBBBA86543322223569BBBBRR..";
            5'd9:  row = ".RR79BBBB964433322222246ABBB9RR.";
            5'd10: row = ".RR7ABBBB8643322222222359BBB9RR.";
            5'd11: row = ".RR7ABBBB864333333222235AABB9RR.";
            5'd12: row = "RR78ABBBB9533222222222249BBB98RR";
            5'd13: row = "RR77ABBBA6555321111122337BBB88RR";
            5'd14: row = "RR87ABBB76888762111378766BBB88RR";
            5'd15: row = "RR87ABBA686322442123323769BA88RR";
            5'd16: row = "RR888AB9755775454134664359BA88RR";
            5'd17: row = "RR8766AA656554465345666549B988RR";
            5'd18: row = "RR97458A6432234654333224596688RR";
            5'd19: row = "RR9745785421224644312222484498RR";
            5'd20: row = ".RR85567541112662341111146359RR.";
            5'd21: row = ".RR85668631115641143111144169RR.";
            5'd22: row = ".RRA6468631136762353221144369RR.";
            5'd23: row = "..RR846852235555334432224337RR..";
            5'd24: row = "..RRRAA85224555322443322524RRR..";
            5'd25: row = "...RRBB86314653322255212788RR...";
            5'd26: row = "....RRB9641265111114411489RR....";
            5'd27: row = ".....RRR6512664111551126RRR.....";
            5'd28: row = "......RRR63255432342124RRR......";
            5'd29: row = ".......RRRRR45543332RRRRR.......";
            5'd30: row = ".........RRRRRRRRRRRRRR.........";
            5'd31: row = "............RRRRRRRR............";
            default: row = {IMG_W{"."}};
        endcase

        // Carácter de la columna (el primer carácter del texto es la columna 0)
        pixel_char = row[8*(IMG_W-1-x) +: 8];

        // Carácter -> color de 12 bits (RGB 4-4-4)
        case (pixel_char)
            "1": pixel_color = 12'hEBA;   // piel clara
            "2": pixel_color = 12'hEA8;
            "3": pixel_color = 12'hE97;
            "4": pixel_color = 12'hD86;
            "5": pixel_color = 12'hC75;
            "6": pixel_color = 12'hA54;   // piel en sombra
            "7": pixel_color = 12'h543;
            "8": pixel_color = 12'h532;
            "9": pixel_color = 12'h421;
            "A": pixel_color = 12'h110;   // cabello
            "B": pixel_color = 12'h000;
            "R": pixel_color = 12'hF22;   // borde rojo
            default: pixel_color = 12'h000;
        endcase
    end

    // Salida registrada
    always @(posedge clk) begin
        color  <= pixel_color;
        opaque <= (pixel_char != ".");
    end
endmodule
