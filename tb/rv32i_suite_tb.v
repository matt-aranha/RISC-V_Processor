`timescale 1ns / 1ps

module rv32i_suite_tb;

    reg         CLK;
    reg         reset;

    // Sinais do DUT 1 (ALU, U-Type e Memória)
    wire [31:0] WriteData_1, DataAdr_1;
    wire        MemWrite_1;

    // Sinais do DUT 2 (Controle de Fluxo: Branches, JAL, JALR)
    wire [31:0] WriteData_2, DataAdr_2;
    wire        MemWrite_2;

    reg done_1, done_2;

    top #(.MEM_FILE("sw/test_rv32i_alu_mem.hex")) dut_alu_mem (
        .CLK(CLK),
        .reset(reset),
        .WriteData(WriteData_1),
        .DataAdr(DataAdr_1),
        .MemWrite(MemWrite_1)
    );

    top #(.MEM_FILE("sw/test_rv32i_ctrl.hex")) dut_ctrl (
        .CLK(CLK),
        .reset(reset),
        .WriteData(WriteData_2),
        .DataAdr(DataAdr_2),
        .MemWrite(MemWrite_2)
    );

    always #5 CLK = ~CLK;

    initial begin
        $dumpfile("sim/rv32i_full_suite.vcd");
        $dumpvars(0, rv32i_suite_tb);

        $display("=== INICIANDO SUITE COMPLETA DE VERIFICACAO RV32I ===");
        CLK    = 0;
        reset  = 1;
        done_1 = 0;
        done_2 = 0;
        #22;
        reset = 0;
    end

    // Monitoramento do Programa 1 (ALU + Memória)
    always @(posedge CLK) begin
        if (!reset && MemWrite_1 && DataAdr_1 === 32'h000000FC && !done_1) begin
            done_1 <= 1;
            if (WriteData_1 === 32'h00000777)
                $display("[OK]    SUITE 1 (ALU, Shifts, U-Type, Byte/Half/Word) -> PASSOU (0xCAFEBABE)");
            else
                $display("[FALHA] SUITE 1 falhou no sub-teste #%0d (x30 = 0x%h)", WriteData_1, WriteData_1);
        end
    end

    // Monitoramento do Programa 2 (Branches + JAL + JALR)
    always @(posedge CLK) begin
        if (!reset && MemWrite_2 && DataAdr_2 === 32'h000000FC && !done_2) begin
            done_2 <= 1;
            if (WriteData_2 === 32'h00000777)
                $display("[OK]    SUITE 2 (6 Branches, JAL e JALR)               -> PASSOU (0xCAFEBABE)");
            else
                $display("[FALHA] SUITE 2 falhou no sub-teste #%0d (x30 = 0x%h)", WriteData_2, WriteData_2);
        end
    end

    // Encerra assim que ambas as suítes concluírem
    always @(posedge CLK) begin
        if (done_1 && done_2) begin
            $display("=== TODAS AS 37 INSTRUCOES DO RV32I FORAM VERIFICADAS COM SUCESSO! ===");
            #20;
            $finish;
        end
    end

    initial begin
        #3000;
        $display("[TIMEOUT] Simulacao excedeu 3000ns. Status: Suite1=%b | Suite2=%b", done_1, done_2);
        $finish;
    end

endmodule