`timescale 1ns / 1ps

module aludec (
    input  wire       opb5,                 // Instr[5]
    input  wire [2:0] funct3,               // Instr[14:12]
    input  wire       funct7b5,             // Instr[30]
    input  wire [1:0] ALUOp,
    output reg  [3:0] ALUControl
);

    wire RtypeSub;
    assign RtypeSub = funct7b5 & opb5;      // Verdadeiro apenas para instrução SUB (R-Type)

    always @(*) begin
        case (ALUOp)
            2'b00: ALUControl = 4'b0000;    // ADD (lw, sw, jalr, auipc)

            2'b01: begin                    // Operações para Branches
                case (funct3)
                    3'b000, 3'b001: ALUControl = 4'b0001; // SUB  (beq, bne)
                    3'b100, 3'b101: ALUControl = 4'b0011; // SLT  (blt, bge)
                    3'b110, 3'b111: ALUControl = 4'b0100; // SLTU (bltu, bgeu)
                    default:        ALUControl = 4'b0001;
                endcase
            end

            2'b10: begin                    // Instruções R-Type e I-Type ALU
                case (funct3)
                    3'b000:  ALUControl = RtypeSub ? 4'b0001 : 4'b0000;     // SUB ou ADD/ADDI
                    3'b001:  ALUControl = 4'b0010;                          // SLL / SLLI
                    3'b010:  ALUControl = 4'b0011;                          // SLT / SLTI
                    3'b011:  ALUControl = 4'b0100;                          // SLTU / SLTIU
                    3'b100:  ALUControl = 4'b0101;                          // XOR / XORI
                    3'b101:  ALUControl = funct7b5 ? 4'b0111 : 4'b0110;     // SRA/SRAI ou SRL/SRLI
                    3'b110:  ALUControl = 4'b1000;                          // OR / ORI
                    3'b111:  ALUControl = 4'b1001;                          // AND / ANDI
                    default: ALUControl = 4'b0000;
                endcase
            end

            default: ALUControl = 4'b0000;
        endcase
    end

endmodule
