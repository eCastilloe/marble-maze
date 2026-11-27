// tilt_control: convierte las lecturas crudas del ADXL345 en inclinación útil.
// Filtro IIR contra ruido, tara con KEY[0], zona muerta y saturación.
// También genera el "nivel de burbuja" para LEDR.
// Escala: 1 g = 256 (FULL_RES, ±2 g).
// Subsistema: Sensor y Control
module tilt_control (
    input  wire               clk,
    input  wire               tare,
    input  wire               sample_valid,
    input  wire signed [15:0] accel_x_raw,
    input  wire signed [15:0] accel_y_raw,
    output reg  signed [9:0]  tilt_x,
    output reg  signed [9:0]  tilt_y,
    output reg         [9:0]  level_leds
);
    localparam FILTER_SHIFT = 2;    // y += (x - y) / 4
    localparam DEAD_ZONE    = 8;    // ~30 mg
    localparam TILT_MAX     = 511;
    localparam BUBBLE_SHIFT = 5;    // 32 cuentas por LED

    reg signed [15:0] filt_x, filt_y;
    reg signed [15:0] offset_x, offset_y;

    initial begin
        filt_x = 16'sd0;   filt_y = 16'sd0;
        offset_x = 16'sd0; offset_y = 16'sd0;
        tilt_x = 10'sd0;   tilt_y = 10'sd0;
        level_leds = 10'd0;
    end

    // Zona muerta + saturación a 10 bits con signo
    function signed [9:0] shape;
        input signed [15:0] value;
        begin
            // primero se recorta y después se quita lo muy chiquito
            if (value > TILT_MAX)                            shape = TILT_MAX;
            else if (value < -TILT_MAX)                      shape = -TILT_MAX;
            else if (value > -DEAD_ZONE && value < DEAD_ZONE) shape = 10'sd0;
            else                                             shape = value[9:0];
        end
    endfunction

    // Filtro paso bajas en cada muestra nueva
    always @(posedge clk) begin
        if (sample_valid) begin
            // solo avanza 1/4 de la diferencia, así se suaviza el ruido
            filt_x <= filt_x + ((accel_x_raw - filt_x) >>> FILTER_SHIFT);
            filt_y <= filt_y + ((accel_y_raw - filt_y) >>> FILTER_SHIFT);
        end
    end

    // Tara: la posición actual pasa a ser el cero
    always @(posedge clk) begin
        if (tare) begin
            // lo que se esté midiendo en este momento queda como cero
            offset_x <= filt_x;
            offset_y <= filt_y;
        end
    end

    // Inclinación final
    always @(posedge clk) begin
        // X se resta al revés que Y para que coincida con la pantalla
        tilt_x <= shape(offset_x - filt_x);
        tilt_y <= shape(filt_y - offset_y);
    end

    // Nivel de burbuja: un LED según la inclinación en X (en reposo, LEDR[5])
    wire signed [9:0] bubble_pos = (tilt_x >>> BUBBLE_SHIFT) + 10'sd5;
    always @(posedge clk) begin
        if (bubble_pos < 0)       level_leds <= 10'b00_0000_0001;
        else if (bubble_pos > 9)  level_leds <= 10'b10_0000_0000;
        else                      level_leds <= 10'd1 << bubble_pos[3:0];
    end
endmodule
