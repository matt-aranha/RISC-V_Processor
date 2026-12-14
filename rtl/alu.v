`timescale 1ns / 1ps

module alu (
    input  wire [31:0]  SrcA,
    input  wire [31:0]  SrcB,
    input  wire [3:0]   ALUControl,    // Com 4 bits, temos 2^4 = 16 instruções possíveis. Precisamos de 10 para cobri o RV32i.
    output reg  [31:0]  ALUResult,     // ALUResult não é uma Flip-Flop. Tá declarado como 'reg' por regra de sintaxe do Verilog.
    output wire         Zero
    );  // Portas

    // Flag Zero: Ativada (1) sempre que o resultado for == 0.
    assign Zero = (ALUResult == 32'b0);

    // MUX das Operações:
    always @(*) begin
        case (ALUControl)
            4'b0000: ALUResult = SrcA + SrcB;                                           // Soma (add, addi, lw, sw, auipc, jal, jalr).
            4'b0001: ALUResult = SrcA - SrcB;                                           // Subtração (sub, beq, bne).
            4'b0010: ALUResult = SrcA << SrcB[4:0];                                     // Shift Left Lógico (sll, slli).
            4'b0011: ALUResult = ($signed(SrcA) < $signed(SrcB)) ? 32'd1 : 32'd0;       // Set Less Than com sinal (slt, slti, blt, bge) => Define como 1 se SrcA for menor que SrcB.
            4'b0100: ALUResult = (SrcA < SrcB) ? 32'd1 : 32'd0;                         // Set Less Than sem sinal (sltu, sltiu, bltu, bgeu).
            4'b0101: ALUResult = SrcA ^ SrcB;                                           // XOR (xor, xori) 
            4'b0110: ALUResult = SrcA >> SrcB[4:0];                                     // Shift Right Lógico (srl, srli). 
            4'b0111: ALUResult = $signed(SrcA) >>> SrcB[4:0];                           // Shift Right Aritmético (sra, srai). 
            4'b1000: ALUResult = SrcA | SrcB;                                           // OR (or, ori).
            4'b1001: ALUResult = SrcA & SrcB;                                           // AND (and, andi).
            default: ALUResult = 32'b0;
        endcase
    end
    
endmodule
