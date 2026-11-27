// debounce: limpia un botón KEY (activo en bajo).
// Sincroniza con doble flip-flop, exige 20 ms estable y da un pulso al presionar.
// Subsistema: Mecánicas e Integración
module debounce (
    input  wire clk,
    input  wire button_n,
    output reg  press_pulse
);
    localparam STABLE_CYCLES = 1_000_000;  // 20 ms a 50 MHz

    reg        sync_0, sync_1;
    reg        pressed;       // estado limpio del botón (1 = presionado)
    reg [19:0] stable_count;

    initial begin
        sync_0 = 1'b1;  sync_1 = 1'b1;
        stable_count = 20'd0;
        pressed = 1'b0; press_pulse = 1'b0;
    end

    // Sincronizador
    always @(posedge clk) begin
        sync_0 <= button_n;
        sync_1 <= sync_0;
    end

    // Antirrebote: el estado cambia solo si la entrada se mantiene estable
    always @(posedge clk) begin
        press_pulse <= 1'b0;
        if (~sync_1 == pressed) begin
            stable_count <= 20'd0;
        end else if (stable_count == STABLE_CYCLES - 1) begin
            stable_count <= 20'd0;
            pressed      <= ~sync_1;
            press_pulse  <= ~sync_1;
        end else begin
            stable_count <= stable_count + 1'b1;
        end
    end
endmodule
