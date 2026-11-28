`timescale 1ns / 1ps

module regfile (
    input wire         CLK,
    input wire         WE3,
    input wire  [4:0]  A1,
    input wire  [4:0]  A2,
    input wire  [4:0]  A3,
    input wire  [31:0] WD3,
    
    output wire [31:0] RD1,
    output wire [31:0] RD2
    );

    // Matriz de 32 registradores de 32 bits cada (x0 até x31)
    reg [31:0] rf [31:0];

    // Inicializando todos registradores com 32'b0
    integer i;
    initial begin
        for (i = 0; i < 32; i = i + 1) begin
            rf[i] = 32'b0;
        end
    end

    // Escrita síncrona no RegFile durante a borda de descida do clock
    always @(negedge CLK) begin
        if (WE3 && (A3 != 5'b0)) begin      // Se WE = 1 e o reg de destino não for o x0, então escreve WD3 em A3.
            rf[A3] <= WD3;
        end
    end

    // Leitura assíncrona das saídas RD1 e RD2
    assign RD1 = (A1 != 5'd0) ? rf[A1] : 32'b0;
    assign RD2 = (A2 != 5'd0) ? rf[A2]  : 32'b0;
    
endmodule