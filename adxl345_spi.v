// adxl345_spi: maestro SPI Modo 3 (CPOL=1, CPHA=1), 4 hilos, SCLK = 1 MHz.
// Al encender configura el ADXL345, lee DEVID (debe ser 0xE5) y luego
// lee X/Y en bucle (lectura multibyte de DATAX0..DATAY1).
// Subsistema: Sensor y Control
module adxl345_spi (
    input  wire               clk,
    output reg                spi_cs_n,
    output reg                spi_sclk,
    output reg                spi_mosi,
    input  wire               spi_miso,
    output reg         [7:0]  device_id,
    output reg  signed [15:0] accel_x,
    output reg  signed [15:0] accel_y,
    output reg                sample_valid
);
    localparam HALF_PERIOD = 25;      // 50 MHz / (2 * 25) = 1 MHz
    localparam WAIT_CYCLES = 50_000;  // 1 ms entre transacciones

    // Pasos de la secuencia
    localparam STEP_FORMAT = 3'd0, STEP_RATE = 3'd1, STEP_POWER = 3'd2,
               STEP_DEVID  = 3'd3, STEP_DATA = 3'd4;

    // Estados de la FSM
    localparam S_WAIT = 3'd0, S_START = 3'd1, S_LOW = 3'd2, S_HIGH = 3'd3, S_STOP = 3'd4;

    reg [2:0]  state, next_state;
    reg [2:0]  step;
    reg [4:0]  tick_count;
    reg [15:0] wait_count;
    reg [5:0]  bits_left;
    reg [39:0] tx_shift;
    reg [39:0] rx_shift;
    reg [39:0] tx_load;
    reg [5:0]  bits_load;

    initial begin
        state        = S_WAIT;
        step         = STEP_FORMAT;
        tick_count   = 5'd0;
        wait_count   = 16'd0;
        bits_left    = 6'd0;
        tx_shift     = 40'd0;
        rx_shift     = 40'd0;
        spi_cs_n     = 1'b1;
        spi_sclk     = 1'b1;
        spi_mosi     = 1'b0;
        device_id    = 8'h00;
        accel_x      = 16'sd0;
        accel_y      = 16'sd0;
        sample_valid = 1'b0;
    end

    // Enable cada medio periodo de SCLK
    wire tick = (tick_count == HALF_PERIOD - 1);
    always @(posedge clk)
        tick_count <= tick ? 5'd0 : tick_count + 1'b1;

    // Transacción de cada paso: {encabezado, datos} y número de bits.
    // Encabezado: bit7 = R/W (1 lee), bit6 = MB (multibyte), bits5:0 = registro
    always @(*) begin
        case (step)
            STEP_FORMAT: begin tx_load = {8'h31, 8'h08, 24'd0}; bits_load = 6'd16; end // DATA_FORMAT: FULL_RES, ±2 g
            STEP_RATE:   begin tx_load = {8'h2C, 8'h0A, 24'd0}; bits_load = 6'd16; end // BW_RATE: 100 Hz
            STEP_POWER:  begin tx_load = {8'h2D, 8'h08, 24'd0}; bits_load = 6'd16; end // POWER_CTL: medición
            STEP_DEVID:  begin tx_load = {8'h80, 32'd0};        bits_load = 6'd16; end // leer DEVID
            // F2 = leer + varios bytes + empezar en el registro 0x32
            default:     begin tx_load = {8'hF2, 32'd0};        bits_load = 6'd40; end // leer 0x32..0x35
        endcase
    end

    // Registro de estado
    always @(posedge clk)
        state <= next_state;

    // Siguiente estado
    always @(*) begin
        next_state = state;
        case (state)
            S_WAIT:  if (wait_count == WAIT_CYCLES - 1) next_state = S_START;
            S_START: if (tick) next_state = S_LOW;
            S_LOW:   if (tick) next_state = S_HIGH;
            S_HIGH:  if (tick) next_state = (bits_left == 6'd1) ? S_STOP : S_LOW;
            S_STOP:  if (tick) next_state = S_WAIT;
            default: next_state = S_WAIT;
        endcase
    end

    // Datos y señales SPI
    always @(posedge clk) begin
        sample_valid <= 1'b0;
        case (state)
            // al terminar la espera se carga lo que toca mandar y se baja CS
            S_WAIT: begin
                wait_count <= wait_count + 1'b1;
                if (next_state == S_START) begin
                    wait_count <= 16'd0;
                    tx_shift   <= tx_load;
                    bits_left  <= bits_load;
                    spi_cs_n   <= 1'b0;
                end
            end

            // Flanco de bajada: se pone el siguiente bit en MOSI
            S_LOW: if (tick) begin
                spi_sclk <= 1'b0;
                // sale primero el bit más alto y se recorre para dejar el siguiente
                spi_mosi <= tx_shift[39];
                tx_shift <= tx_shift << 1;
            end

            // Flanco de subida: se muestrea MISO
            S_HIGH: if (tick) begin
                spi_sclk  <= 1'b1;
                // lo que llega del sensor va entrando por la derecha
                rx_shift  <= {rx_shift[38:0], spi_miso};
                bits_left <= bits_left - 1'b1;
            end

            // Fin de transacción: se guardan los datos y se avanza de paso
            S_STOP: if (tick) begin
                spi_cs_n <= 1'b1;
                case (step)
                    STEP_DEVID: begin
                        device_id <= rx_shift[7:0];
                        step      <= STEP_DATA;
                    end
                    STEP_DATA: begin
                        // el sensor manda primero el byte bajo, por eso se voltean
                        accel_x      <= {rx_shift[23:16], rx_shift[31:24]};
                        accel_y      <= {rx_shift[7:0],   rx_shift[15:8]};
                        sample_valid <= 1'b1;
                    end
                    default:
                        step <= step + 1'b1;
                endcase
            end

            default: ;
        endcase
    end
endmodule
