`timescale 1ns / 1ps

module maindec (
    input wire  [6:0] op,
    output wire [1:0] ResultSrc,
    output wire       MemWrite,
    output wire       Branch,
    output wire       ALUSrcA,
    output wire       ALUSrcB,
    output wire       RegWrite,
    output wire       Jump,
    output wire       Jalr,
    output wire [2:0] ImmSrc,
    output wire [1:0] ALUOp
    );

    reg [13:0] controls;

    // Desempacota os 14 bits do sinal de controle para as Flags de saída
    assign {RegWrite, ImmSrc, ALUSrcA, ALUSrcB, MemWrite, ResultSrc, Branch, Jump, Jalr, ALUOp} = controls;

    always @(*) begin
        case (op)
            //                     RegW_ImmSrc_SrcA_SrcB_MemW_ResSrc_Br_Jmp_Jalr_ALUOp
            7'b0000011: controls = 14'b1___000____0____1____0____01_____0__0___0____00;     // Load (lw, lh, lb, lhu, lbu)
            7'b0100011: controls = 14'b0___001____0____1____1____00_____0__0___0____00;     // Store (sw, sh, sb)
            7'b0110011: controls = 14'b1___000____0____0____0____00_____0__0___0____10;     // R-Type
            7'b1100011: controls = 14'b0___010____0____0____0____00_____1__0___0____01;     // Branch
            7'b0010011: controls = 14'b1___000____0____1____0____00_____0__0___0____10;     // I-Type ALU
            7'b1101111: controls = 14'b1___011____0____0____0____10_____0__1___0____00;     // jal
            7'b1100111: controls = 14'b1___000____0____1____0____10_____0__0___1____00;     // jalr
            7'b0110111: controls = 14'b1___100____0____0____0____11_____0__0___0____00;     // lui
            7'b0010111: controls = 14'b1___100____1____1____0____00_____0__0___0____00;     // auipc
            default:    controls = 14'b0___000____0____0____0____00_____0__0___0____00;     // NOP / Instruções de sistema
        endcase
    end

endmodule
