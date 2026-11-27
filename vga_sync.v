// vga_sync: temporización VGA 640x480 @ 60 Hz.
// Genera un enable de 25 MHz desde 50 MHz, los contadores de barrido,
// HS/VS (activos en bajo), la zona visible y un pulso al iniciar el borrado vertical.
// Subsistema: Gráficos y VGA
module vga_sync (
    input  wire       clk,
    output reg        pixel_en,
    output reg  [9:0] pixel_x,
    output reg  [9:0] pixel_y,
    output wire       video_on,
    output wire       hsync,
    output wire       vsync,
    output wire       frame_tick
);
    localparam H_VISIBLE = 640, H_FRONT = 16, H_SYNC = 96, H_TOTAL = 800;
    localparam V_VISIBLE = 480, V_FRONT = 10, V_SYNC = 2,  V_TOTAL = 525;

    initial begin
        pixel_en = 1'b0;
        pixel_x  = 10'd0;
        pixel_y  = 10'd0;
    end

    // 50 MHz / 2 = 25 MHz: pixel_en vale 1 un ciclo de cada dos
    always @(posedge clk)
        pixel_en <= ~pixel_en;

    // Contadores horizontal y vertical
    always @(posedge clk) begin
        if (pixel_en) begin
            // al terminar una línea se pasa a la siguiente
            if (pixel_x == H_TOTAL - 1) begin
                pixel_x <= 10'd0;
                pixel_y <= (pixel_y == V_TOTAL - 1) ? 10'd0 : pixel_y + 1'b1;
            end else begin
                pixel_x <= pixel_x + 1'b1;
            end
        end
    end

    assign video_on   = (pixel_x < H_VISIBLE) && (pixel_y < V_VISIBLE);
    // la sincronía va en bajo y empieza después del porche delantero
    assign hsync      = ~((pixel_x >= H_VISIBLE + H_FRONT) && (pixel_x < H_VISIBLE + H_FRONT + H_SYNC));
    assign vsync      = ~((pixel_y >= V_VISIBLE + V_FRONT) && (pixel_y < V_VISIBLE + V_FRONT + V_SYNC));
    // un pulso por cuadro cuando ya no se ve nada: ahí se mueve el juego
    assign frame_tick = pixel_en && (pixel_x == 0) && (pixel_y == V_VISIBLE);
endmodule
