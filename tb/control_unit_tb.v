`timescale 1ns / 1ps

module control_unit_tb;

    reg  [6:0] op;
    reg  [2:0] funct3;
    reg        funct7b5;
    reg        Zero;
    reg        ALUResult0;

    wire [1:0] PCSrc;
    wire [1:0] ResultSrc;
    wire       MemWrite;
    wire [3:0] ALUControl;
    wire       ALUSrcA;
    wire       ALUSrcB;
    wire [2:0] ImmSrc;
    wire       RegWrite;

    control_unit uut (
        .op(op),
        .funct3(funct3),
        .funct7b5(funct7b5),
        .Zero(Zero),
        .ALUResult0(ALUResult0),
        .PCSrc(PCSrc),
        .ResultSrc(ResultSrc),
        .MemWrite(MemWrite),
        .ALUControl(ALUControl),
        .ALUSrcA(ALUSrcA),
        .ALUSrcB(ALUSrcB),
        .ImmSrc(ImmSrc),
        .RegWrite(RegWrite)
    );

    initial begin
        $dumpfile("sim/control_wave.vcd");
        $dumpvars(0, control_unit_tb);

        $display("=== INICIANDO TESTBENCH DA CONTROL UNIT RV32I ===");

        // 1. ADD (R-Type: op=0110011, funct3=000, funct7b5=0)
        op = 7'b0110011; funct3 = 3'b000; funct7b5 = 0; Zero = 0; ALUResult0 = 0; #10;
        if (RegWrite === 1 && ALUControl === 4'b0000 && ALUSrcB === 0 && ResultSrc === 2'b00)
            $display("[OK]    ADD  -> ALUControl=%b RegWrite=%b", ALUControl, RegWrite);
        else
            $display("[FALHA] ADD");


        // 2. SUB (R-Type: op=0110011, funct3=000, funct7b5=1)
        op = 7'b0110011; funct3 = 3'b000; funct7b5 = 1; #10;
        if (ALUControl === 4'b0001)
            $display("[OK]    SUB  -> ALUControl=%b", ALUControl);
        else
            $display("[FALHA] SUB");


        // 3. ADDI com imediato negativo (op=0010011, funct3=000, funct7b5=1) -> NÃO pode virar SUB!
        op = 7'b0010011; funct3 = 3'b000; funct7b5 = 1; #10;
        if (ALUControl === 4'b0000 && ALUSrcB === 1 && ImmSrc === 3'b000)
            $display("[OK]    ADDI -> ALUControl=%b (manteve ADD mesmo com bit30=1)", ALUControl);
        else
            $display("[FALHA] ADDI");


        // 4. SRAI (op=0010011, funct3=101, funct7b5=1) -> Deve ativar SRA (4'b0111)
        op = 7'b0010011; funct3 = 3'b101; funct7b5 = 1; #10;
        if (ALUControl === 4'b0111)
            $display("[OK]    SRAI -> ALUControl=%b", ALUControl);
        else
            $display("[FALHA] SRAI");


        // 5. LW (op=0000011)
        op = 7'b0000011; funct3 = 3'b010; funct7b5 = 0; #10;
        if (RegWrite === 1 && MemWrite === 0 && ALUSrcB === 1 && ResultSrc === 2'b01 && ALUControl === 4'b0000)
            $display("[OK]    LW   -> ResultSrc=%b ALUSrcB=%b", ResultSrc, ALUSrcB);
        else
            $display("[FALHA] LW");


        // 6. SW (op=0100011)
        op = 7'b0100011; funct3 = 3'b010; #10;
        if (RegWrite === 0 && MemWrite === 1 && ImmSrc === 3'b001)
            $display("[OK]    SW   -> MemWrite=%b ImmSrc=%b", MemWrite, ImmSrc);
        else
            $display("[FALHA] SW");


        // 7. BEQ tomado (Zero=1) e não tomado (Zero=0)
        op = 7'b1100011; funct3 = 3'b000; Zero = 1; #10;
        if (PCSrc === 2'b01 && ALUControl === 4'b0001)
            $display("[OK]    BEQ (Zero=1) -> PCSrc=%b (Desvio tomado)", PCSrc);
        else
            $display("[FALHA] BEQ (Zero=1)");

        Zero = 0; #10;
        if (PCSrc === 2'b00)
            $display("[OK]    BEQ (Zero=0) -> PCSrc=%b (PC+4)", PCSrc);
        else
            $display("[FALHA] BEQ (Zero=0)");


        // 8. BLT tomado (ALUResult0=1)
        op = 7'b1100011; funct3 = 3'b100; ALUResult0 = 1; #10;
        if (PCSrc === 2'b01 && ALUControl === 4'b0011)
            $display("[OK]    BLT (SLT=1)  -> PCSrc=%b ALUControl=%b", PCSrc, ALUControl);
        else
            $display("[FALHA] BLT");


        // 9. JAL, JALR, LUI e AUIPC
        op = 7'b1101111; #10; // JAL
        if (PCSrc === 2'b01 && ResultSrc === 2'b10 && ImmSrc === 3'b011 && RegWrite === 1)
            $display("[OK]    JAL  -> PCSrc=%b ResultSrc=%b", PCSrc, ResultSrc);
        else
            $display("[FALHA] JAL");

        op = 7'b1100111; funct3 = 3'b000; #10; // JALR
        if (PCSrc === 2'b10 && ResultSrc === 2'b10 && ALUSrcB === 1 && RegWrite === 1)
            $display("[OK]    JALR -> PCSrc=%b ResultSrc=%b", PCSrc, ResultSrc);
        else
            $display("[FALHA] JALR");

        op = 7'b0110111; #10; // LUI
        if (ResultSrc === 2'b11 && ImmSrc === 3'b100 && RegWrite === 1)
            $display("[OK]    LUI  -> ResultSrc=%b ImmSrc=%b", ResultSrc, ImmSrc);
        else
            $display("[FALHA] LUI");

        op = 7'b0010111; #10; // AUIPC
        if (ALUSrcA === 1 && ALUSrcB === 1 && ResultSrc === 2'b00 && ImmSrc === 3'b100)
            $display("[OK]    AUIPC-> ALUSrcA=%b ALUSrcB=%b ResultSrc=%b", ALUSrcA, ALUSrcB, ResultSrc);
        else
            $display("[FALHA] AUIPC");

        $display("=== SIMULACAO CONCLUIDA ===");
        $finish;
    end

endmodule
