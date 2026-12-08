`timescale 1ns / 1ps

// Convenção dos programas de teste (ver scripts/gen_tests.py):
//   SUCESSO -> sw 0x777 em 0xFC
//   FALHA   -> sw x30 (numero do sub-teste) em 0xF8
module rv32i_suite_tb;

    reg CLK;
    reg reset;

    // Sinais observados de cada DUT
    wire [31:0] WriteData_1, DataAdr_1, WriteData_2, DataAdr_2, WriteData_3, DataAdr_3;
    wire        MemWrite_1, MemWrite_2, MemWrite_3;

    // Estado de cada suíte
    reg done_1, done_2, done_3;   // terminou (com sucesso ou falha)
    reg pass_1, pass_2, pass_3;   // terminou com sucesso

    top #(.MEM_FILE("sw/test_rv32i_alu_mem.hex")) dut_alu_mem (
        .CLK(CLK), .reset(reset),
        .WriteData(WriteData_1), .DataAdr(DataAdr_1), .MemWrite(MemWrite_1)
    );

    top #(.MEM_FILE("sw/test_rv32i_ctrl.hex")) dut_ctrl (
        .CLK(CLK), .reset(reset),
        .WriteData(WriteData_2), .DataAdr(DataAdr_2), .MemWrite(MemWrite_2)
    );

    top #(.MEM_FILE("sw/test_rv32i_jalr.hex")) dut_jalr (
        .CLK(CLK), .reset(reset),
        .WriteData(WriteData_3), .DataAdr(DataAdr_3), .MemWrite(MemWrite_3)
    );

    always #5 CLK = ~CLK;

    initial begin
        $dumpfile("sim/rv32i_full_suite.vcd");
        $dumpvars(0, rv32i_suite_tb);

        $display("=== INICIANDO SUITE COMPLETA DE VERIFICACAO RV32I ===");
        CLK    = 0;
        reset  = 1;
        done_1 = 0; done_2 = 0; done_3 = 0;
        pass_1 = 0; pass_2 = 0; pass_3 = 0;
        #22;
        reset = 0;
    end

    // Monitor da Suite 1 (ALU, Shifts, U-Type, Byte/Half/Word)
    always @(posedge CLK) begin
        if (!reset && MemWrite_1 && !done_1) begin
            if (DataAdr_1 === 32'h000000FC && WriteData_1 === 32'h00000777) begin
                done_1 <= 1; pass_1 <= 1;
                $display("[OK]    SUITE 1 (ALU, Shifts, U-Type, Byte/Half/Word)  -> PASSOU");
            end else if (DataAdr_1 === 32'h000000F8) begin
                done_1 <= 1;
                $display("[FALHA] SUITE 1 falhou no sub-teste #%0d", WriteData_1);
            end
        end
    end

    // Monitor da Suite 2 (Branches, JAL, JALR)
    always @(posedge CLK) begin
        if (!reset && MemWrite_2 && !done_2) begin
            if (DataAdr_2 === 32'h000000FC && WriteData_2 === 32'h00000777) begin
                done_2 <= 1; pass_2 <= 1;
                $display("[OK]    SUITE 2 (6 Branches, JAL e JALR)               -> PASSOU");
            end else if (DataAdr_2 === 32'h000000F8) begin
                done_2 <= 1;
                $display("[FALHA] SUITE 2 falhou no sub-teste #%0d", WriteData_2);
            end
        end
    end

    // Monitor da Suite 3 (JALR com rd == rs1 e bit 0 do alvo)
    always @(posedge CLK) begin
        if (!reset && MemWrite_3 && !done_3) begin
            if (DataAdr_3 === 32'h000000FC && WriteData_3 === 32'h00000777) begin
                done_3 <= 1; pass_3 <= 1;
                $display("[OK]    SUITE 3 (JALR rd==rs1, bit 0 do alvo)          -> PASSOU");
            end else if (DataAdr_3 === 32'h000000F8) begin
                done_3 <= 1;
                $display("[FALHA] SUITE 3 falhou no sub-teste #%0d", WriteData_3);
            end
        end
    end

    // Encerra quando todas as suítes terminarem; o resumo depende dos resultados
    always @(posedge CLK) begin
        if (done_1 && done_2 && done_3) begin
            if (pass_1 && pass_2 && pass_3)
                $display("=== TODAS AS SUITES PASSARAM: RV32I (37 instrucoes) VERIFICADO ===");
            else
                $display("=== HA SUITES COM FALHA: veja as mensagens acima ===");
            #20;
            $finish;
        end
    end

    // Timeout de seguranca
    initial begin
        #5000;
        $display("[TIMEOUT] Suite1=%b/%b | Suite2=%b/%b | Suite3=%b/%b (done/pass)",
                 done_1, pass_1, done_2, pass_2, done_3, pass_3);
        $finish;
    end

endmodule
