`timescale 1ns / 1ps

module dmem #(
    parameter DEPTH = 256 // Capacidade em palavras (potencia de 2): 256 = 1 KB; 1024 = 4 KB
)(
    input  wire        CLK,
    input  wire        WE,
    input  wire [2:0]  funct3, // Define largura (byte, half, word) e sinal
    input  wire [31:0] A,
    input  wire [31:0] WD,
    output reg  [31:0] RD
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

    reg [31:0] RAM [0:DEPTH-1];

    wire [31:0] word_read;
    reg  [7:0]  selected_byte;
    reg  [15:0] selected_half;

    integer i;
    initial begin
        for (i = 0; i < DEPTH; i = i + 1) begin
            RAM[i] = 32'b0;
        end
    end

    // Palavra de 32 bits alinhada: indice = A[AW+1:2]
    assign word_read = RAM[A[AW+1:2]];

    // Seleção do byte (A[1:0]) e da meia-palavra (A[1]) em arquitetura Little-Endian
    always @(*) begin
        case (A[1:0])
            2'b00: selected_byte = word_read[7:0];
            2'b01: selected_byte = word_read[15:8];
            2'b10: selected_byte = word_read[23:16];
            2'b11: selected_byte = word_read[31:24];
        endcase

        selected_half = A[1] ? word_read[31:16] : word_read[15:0];
    end

    // Lógica de Leitura Assíncrona (Load)
    always @(*) begin
        case (funct3)
            3'b000:  RD = {{24{selected_byte[7]}}, selected_byte};      // lb
            3'b001:  RD = {{16{selected_half[15]}}, selected_half};     // lh
            3'b010:  RD = word_read;                                    // lw
            3'b100:  RD = {24'b0, selected_byte};                       // lbu
            3'b101:  RD = {16'b0, selected_half};                       // lhu
            default: RD = word_read;
        endcase
    end

    // Lógica de Escrita Síncrona (Store)
    always @(posedge CLK) begin
        if (WE) begin
            case (funct3)
                3'b000: begin // sb (Store Byte)
                    case (A[1:0])
                        2'b00: RAM[A[AW+1:2]][7:0]   <= WD[7:0];
                        2'b01: RAM[A[AW+1:2]][15:8]  <= WD[7:0];
                        2'b10: RAM[A[AW+1:2]][23:16] <= WD[7:0];
                        2'b11: RAM[A[AW+1:2]][31:24] <= WD[7:0];
                    endcase
                end
                3'b001: begin // sh (Store Halfword)
                    if (A[1])
                        RAM[A[AW+1:2]][31:16] <= WD[15:0];
                    else
                        RAM[A[AW+1:2]][15:0]  <= WD[15:0];
                end
                3'b010: begin // sw (Store Word)
                    RAM[A[AW+1:2]] <= WD;
                end
                default: RAM[A[AW+1:2]] <= WD;
            endcase
        end
    end

endmodule
