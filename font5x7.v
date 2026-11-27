// font5x7: letras y números de 5x7 puntos (solo los caracteres que usa el juego).
// Dado un carácter ASCII, una fila (0..6, de arriba hacia abajo) y una columna
// (0..4, de izquierda a derecha), dice si ese punto va encendido.
// Cada carácter se guarda como 7 filas de 5 bits (1 = encendido), igual que una ROM.
// Subsistema: Gráficos y VGA
module font5x7 (
    input  wire [7:0] ch,
    input  wire [2:0] row,
    input  wire [2:0] col,
    output wire       on
);
    reg [34:0] glyph;    // 7 filas x 5 bits; la fila 0 son los bits 34:30
    reg [4:0]  row_bits;

    always @(*) begin
        case (ch)
            "A": glyph = 35'b01110_10001_10001_11111_10001_10001_10001;
            "B": glyph = 35'b11110_10001_10001_11110_10001_10001_11110;
            "C": glyph = 35'b01110_10001_10000_10000_10000_10001_01110;
            "E": glyph = 35'b11111_10000_10000_11110_10000_10000_11111;
            "G": glyph = 35'b01110_10001_10000_10111_10001_10001_01111;
            "I": glyph = 35'b01110_00100_00100_00100_00100_00100_01110;
            "K": glyph = 35'b10001_10010_10100_11000_10100_10010_10001;
            "L": glyph = 35'b10000_10000_10000_10000_10000_10000_11111;
            "M": glyph = 35'b10001_11011_10101_10101_10001_10001_10001;
            "N": glyph = 35'b10001_11001_10101_10011_10001_10001_10001;
            "O": glyph = 35'b01110_10001_10001_10001_10001_10001_01110;
            "P": glyph = 35'b11110_10001_10001_11110_10000_10000_10000;
            "R": glyph = 35'b11110_10001_10001_11110_10100_10010_10001;
            "S": glyph = 35'b01111_10000_10000_01110_00001_00001_11110;
            "T": glyph = 35'b11111_00100_00100_00100_00100_00100_00100;
            "U": glyph = 35'b10001_10001_10001_10001_10001_10001_01110;
            "V": glyph = 35'b10001_10001_10001_10001_10001_01010_00100;
            "Y": glyph = 35'b10001_10001_01010_00100_00100_00100_00100;
            "Z": glyph = 35'b11111_00001_00010_00100_01000_10000_11111;
            "0": glyph = 35'b01110_10001_10011_10101_11001_10001_01110;
            "1": glyph = 35'b00100_01100_00100_00100_00100_00100_01110;
            "2": glyph = 35'b01110_10001_00001_00010_00100_01000_11111;
            "3": glyph = 35'b11110_00001_00001_01110_00001_00001_11110;
            "4": glyph = 35'b00010_00110_01010_10010_11111_00010_00010;
            "5": glyph = 35'b11111_10000_11110_00001_00001_10001_01110;
            "6": glyph = 35'b00110_01000_10000_11110_10001_10001_01110;
            "7": glyph = 35'b11111_00001_00010_00100_01000_01000_01000;
            "8": glyph = 35'b01110_10001_10001_01110_10001_10001_01110;
            "9": glyph = 35'b01110_10001_10001_01111_00001_00010_01100;
            default: glyph = 35'd0;    // espacio y demás: vacío
        endcase

        case (row)
            3'd0:    row_bits = glyph[34:30];
            3'd1:    row_bits = glyph[29:25];
            3'd2:    row_bits = glyph[24:20];
            3'd3:    row_bits = glyph[19:15];
            3'd4:    row_bits = glyph[14:10];
            3'd5:    row_bits = glyph[9:5];
            3'd6:    row_bits = glyph[4:0];
            default: row_bits = 5'd0;
        endcase
    end

    // La columna 0 es el bit más a la izquierda (bit 4)
    assign on = (col < 3'd5) && row_bits[3'd4 - col];
endmodule
