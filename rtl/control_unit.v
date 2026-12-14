`timescale 1ns / 1ps

module control_unit (
    input  wire [6:0] op,
    input  wire [2:0] funct3,
    input  wire       funct7b5,
    input  wire       Zero,
    input  wire       ALUResult0,       // Bit menos significativo da ALU (resultado de SLT/SLTU)
    output wire [1:0] PCSrc,
    output wire [1:0] ResultSrc,
    output wire       MemWrite,
    output wire [3:0] ALUControl,
    output wire       ALUSrcA,
    output wire       ALUSrcB,
    output wire [2:0] ImmSrc,
    output wire       RegWrite
);

    wire [1:0] ALUOp;
    wire       Branch;
    wire       Jump;
    wire       Jalr;
    reg        BranchTaken;

    // Instancia do sub-módulo Decoder Principal
    maindec md (
        .op(op),
        .ResultSrc(ResultSrc),
        .MemWrite(MemWrite),
        .Branch(Branch),
        .ALUSrcA(ALUSrcA),
        .ALUSrcB(ALUSrcB),
        .RegWrite(RegWrite),
        .Jump(Jump),
        .Jalr(Jalr),
        .ImmSrc(ImmSrc),
        .ALUOp(ALUOp)
    );

    // Instancia do sub-módulo Decoder ALU
    aludec ad (
        .opb5(op[5]),
        .funct3(funct3),
        .funct7b5(funct7b5),
        .ALUOp(ALUOp),
        .ALUControl(ALUControl)
    );

    // Avalia se a condição do Branch foi satisfeita
    always @(*) begin
        case (funct3)
            3'b000:  BranchTaken = Zero;            // beq
            3'b001:  BranchTaken = ~Zero;           // bne
            3'b100:  BranchTaken = ALUResult0;      // blt
            3'b101:  BranchTaken = ~ALUResult0;     // bge
            3'b110:  BranchTaken = ALUResult0;      // bltu
            3'b111:  BranchTaken = ~ALUResult0;     // bgeu
            default: BranchTaken = 1'b0;
        endcase
    end

    // Seletor do próximo PC:
    // 2'b00 -> PCPlus4 (sequencial)
    // 2'b01 -> PCTarget (Branch tomado ou JAL)
    // 2'b10 -> ALUResult (JALR)
    assign PCSrc = Jalr ? 2'b10 : ((Branch & BranchTaken) | Jump) ? 2'b01 : 2'b00;

endmodule
