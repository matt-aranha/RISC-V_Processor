`timescale 1ns / 1ps

module imem #(
    parameter DEPTH    = 256,               // Capacidade: 256 palavras = 1 KB de instruções
    parameter MEM_FILE = "sw/program.hex"   // Caminho padrão do código de máquina
)(
    input  wire [31:0] A,
    output wire [31:0] RD
);

    reg [31:0] ROM [0:DEPTH-1];

    integer i;
    initial begin
        // Inicializa toda a memória com NOP (addi x0, x0, 0 = 32'h00000013)
        for (i = 0; i < DEPTH; i = i + 1) begin
            ROM[i] = 32'h00000013;
        end
        // Carrega o programa hexadecimal se o arquivo existir
        $readmemh(MEM_FILE, ROM);
    end

    // Leitura assíncrona alinhada por palavra (ignora A[1:0])
    assign RD = ROM[A[9:2]];

endmodule