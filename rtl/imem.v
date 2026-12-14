`timescale 1ns / 1ps

module imem #(
    parameter DEPTH    = 256,               // Capacidade em palavras (potencia de 2): 256 = 1 KB de instruções
    parameter MEM_FILE = "sw/program.hex"   // Caminho padrão do código de máquina
)(
    input  wire [31:0] A,
    output wire [31:0] RD
);

    // Largura do indice de palavra = log2(DEPTH)  (funcao constante, Verilog-2001)
    function integer clog2;
        input integer value;
        integer v;
        begin
            v = value - 1;
            for (clog2 = 0; v > 0; clog2 = clog2 + 1)
                v = v >> 1;
        end
    endfunction

    localparam AW = clog2(DEPTH);   // DEPTH = 256 -> AW = 8 -> A[9:2]; DEPTH = 1024 -> AW = 10 -> A[11:2]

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
    assign RD = ROM[A[AW+1:2]];

endmodule
