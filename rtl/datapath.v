`timescale 1ns / 1ps

module datapath (
    input  wire        CLK,
    input  wire        reset,
    input  wire [1:0]  ResultSrc,
    input  wire [1:0]  PCSrc,
    input  wire        ALUSrcA,
    input  wire        ALUSrcB,
    input  wire        RegWrite,
    input  wire [2:0]  ImmSrc,
    input  wire [3:0]  ALUControl,
    output wire        Zero,
    output wire        ALUResult0,
    output wire [31:0] PC,
    input  wire [31:0] Instr,
    output wire [31:0] ALUResult,
    output wire [31:0] WriteData,
    input  wire [31:0] ReadData
    );

    wire [31:0] PCNext, PCPlus4, PCTarget;
    wire [31:0] ImmExt;
    wire [31:0] RD1, SrcA, SrcB;
    wire [31:0] Result;

    // --- Lógica do Next PC ---
    flopr #(32) pcreg (
        .CLK(CLK),
        .reset(reset),
        .d(PCNext),
        .q(PC)
    );

    adder pcadd4 (
        .a(PC),
        .b(32'd4),
        .y(PCPlus4)
    );

    adder pcaddbranch (
        .a(PC),
        .b(ImmExt),
        .y(PCTarget)
    );

    // 00: PCPlus4 | 01: PCTarget (Branch/JAL) | 10: ALUResult (JALR)
    mux3 #(32) pcmux (
        .d0(PCPlus4),
        .d1(PCTarget),
        .d2({ALUResult[31:1], 1'b0}),   // JALR: (rs1+imm) & ~1
        .s(PCSrc),
        .y(PCNext)
    );

    // --- Lógica do Register File e Extensor ---
    regfile rf (
        .CLK(CLK),
        .WE3(RegWrite),
        .A1(Instr[19:15]),
        .A2(Instr[24:20]),
        .A3(Instr[11:7]),
        .WD3(Result),
        .RD1(RD1),
        .RD2(WriteData)
    );

    extend ext (
        .Instr(Instr[31:7]),
        .ImmSrc(ImmSrc),
        .ImmExt(ImmExt)
    );

    // --- Lógica da ALU ---
    // SrcA: 0 = RD1 | 1 = PC (para AUIPC)
    mux2 #(32) srcamux (
        .d0(RD1),
        .d1(PC),
        .s(ALUSrcA),
        .y(SrcA)
    );

    // SrcB: 0 = RD2 (WriteData) | 1 = ImmExt
    mux2 #(32) srcbmux (
        .d0(WriteData),
        .d1(ImmExt),
        .s(ALUSrcB),
        .y(SrcB)
    );

    alu main_alu (
        .SrcA(SrcA),
        .SrcB(SrcB),
        .ALUControl(ALUControl),
        .ALUResult(ALUResult),
        .Zero(Zero)
    );

    assign ALUResult0 = ALUResult[0];

    // --- Multiplexador de Write-Back (Result) ---
    // 00: ALUResult | 01: ReadData | 10: PCPlus4 (JAL/JALR) | 11: ImmExt (LUI)
    mux4 #(32) resultmux (
        .d0(ALUResult),
        .d1(ReadData),
        .d2(PCPlus4),
        .d3(ImmExt),
        .s(ResultSrc),
        .y(Result)
    );

endmodule
