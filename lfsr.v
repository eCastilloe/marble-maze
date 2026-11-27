// lfsr: generador pseudoaleatorio de 16 bits (LFSR de Fibonacci).
// En cada ciclo de reloj los bits se recorren una posición hacia la izquierda y el bit
// nuevo es el XOR de los bits 15, 13, 12 y 10 (polinomio x^16 + x^14 + x^13 + x^11 + 1).
// Con estos "taps" la secuencia recorre los 65 535 valores distintos de cero antes de
// repetirse. Nunca debe valer 0 (se quedaría atorado), por eso arranca en un valor fijo
// distinto de cero.
// Corre todo el tiempo a 50 MHz: el valor que se toma depende del instante exacto en que
// el jugador presiona KEY[0] o llega a la meta, así que cada partida sale distinta.
// Subsistema: Mecánicas e Integración
module lfsr (
    input  wire        clk,
    output reg  [15:0] value
);
    localparam [15:0] SEED = 16'hACE1;

    initial value = SEED;

    wire feedback = value[15] ^ value[13] ^ value[12] ^ value[10];

    // Recorrido con el bit nuevo a la derecha. Si por alguna razón valiera 0, se recarga
    // la semilla para no quedarse atorado.
    always @(posedge clk)
        value <= (value == 16'd0) ? SEED : {value[14:0], feedback};
endmodule
