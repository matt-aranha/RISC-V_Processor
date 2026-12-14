`timescale  1ns/1ps

module tb_alu;

    // Entradas do DUT.
    reg [31:0] SrcA;
    reg [31:0] SrcB;
    reg [3:0]  ALUControl;

    // Saídas do DUT.
    wire [31:0] ALUResult;
    wire        Zero;

    // Instancia do módulo ALU.
    alu uut (
        .SrcA(SrcA),
        .SrcB(SrcB),
        .ALUControl(ALUControl),
        .ALUResult(ALUResult),
        .Zero(Zero)
    );

    // Task auxiliar para aplicar estímulos, aguardar propagação e validar o resultado.
    task check_op;
        input [3:0]  ctrl;
        input [31:0] a;
        input [31:0] b;
        input [31:0] exp_res;
        input        exp_zero;
        input [63:0] op_name;       // String de até 8 caracteres ASCII para log.
        begin
            ALUControl = ctrl;
            SrcA       = a;
            SrcB       = b;
            #10;                    // Aguarda 10ns para estabilização da lógica combinacional.

            if (ALUResult !== exp_res || Zero !== exp_zero) begin
                $display("[FALHA] %s | Ctrl=%b | A=0x%h B=0x%h | Obtido: Res=0x%h Zero=%b | Esperado: Res=0x%h Zero=%b",
                         op_name, ctrl, a, b, ALUResult, Zero, exp_res, exp_zero);
            end else begin
                $display("[OK]    %s | A=0x%h B=0x%h -> Res=0x%h | Zero=%b",
                         op_name, a, b, ALUResult, Zero);
            end
        end
    endtask

    initial begin
        // Configuração de dump de formas de onda para o GTKWave.
        $dumpfile("sim/alu_wave.vcd");
        $dumpvars(0, tb_alu);

        $display("=== INICIANDO TESTBENCH DA ALU RV32I ===");

            // 1. ADD (4'b0000)
            check_op(4'b0000, 32'd15, 32'd27, 32'd42, 1'b0, "ADD_POS ");
            // Soma que resulta em zero (-10 + 10 = 0) -> Deve ativar Zero = 1.
            check_op(4'b0000, -32'd10, 32'd10, 32'd0, 1'b1, "ADD_ZERO");


            // 2. SUB (4'b0001)
            check_op(4'b0001, 32'd50, 32'd20, 32'd30, 1'b0, "SUB_POS ");
            // Subtração de valores iguais (usado no BEQ) -> Deve ativar Zero = 1.
            check_op(4'b0001, 32'h12345678, 32'h12345678, 32'd0, 1'b1, "SUB_BEQ ");


            // 3. SLL - Shift Left Logical (4'b0010)
            check_op(4'b0010, 32'h00000001, 32'd4, 32'h00000010, 1'b0, "SLL_4   ");
            // Teste da máscara de 5 bits: SrcB = 36 (6'b100100) -> desloca apenas 4 bits (5'b00100).
            check_op(4'b0010, 32'h00000001, 32'd36, 32'h00000010, 1'b0, "SLL_MASK");


            // 4. SLT - Set Less Than com sinal (4'b0011)
            // Caso crítico: -5 (0xFFFFFFFB) < 2 -> Deve retornar 1 (Zero = 0).
            check_op(4'b0011, -32'd5, 32'd2, 32'd1, 1'b0, "SLT_NEG ");
            // Caso falso: 2 < -5 -> Deve retornar 0 (Zero = 1).
            check_op(4'b0011, 32'd2, -32'd5, 32'd0, 1'b1, "SLT_POS ");


            // 5. SLTU - Set Less Than sem sinal (4'b0100)
            // Em unsigned, 0xFFFFFFFB (4294967291) > 2 -> Deve retornar 0 (Zero = 1).
            check_op(4'b0100, -32'd5, 32'd2, 32'd0, 1'b1, "SLTU_BIG");
            // Em unsigned, 2 < 0xFFFFFFFB -> Deve retornar 1 (Zero = 0).
            check_op(4'b0100, 32'd2, -32'd5, 32'd1, 1'b0, "SLTU_SML");


            // 6. XOR (4'b0101)
            check_op(4'b0101, 32'hAAAAAAAA, 32'h55555555, 32'hFFFFFFFF, 1'b0, "XOR_ALT ");


            // 7. SRL - Shift Right Logical (4'b0110)
            // Preenche os bits à esquerda com 0, mesmo se o bit 31 for 1.
            check_op(4'b0110, 32'h80000000, 32'd4, 32'h08000000, 1'b0, "SRL_LOG ");


            // 8. SRA - Shift Right Arithmetic (4'b0111)
            // Caso crítico: número negativo (-16 = 0xFFFFFFF0) >> 2 = -4 (0xFFFFFFFC). Deve replicar o bit de sinal (1) à esquerda.
            check_op(4'b0111, -32'd16, 32'd2, -32'd4, 1'b0, "SRA_NEG ");
            // Número positivo: replica o bit de sinal (0) à esquerda.
            check_op(4'b0111, 32'h40000000, 32'd2, 32'h10000000, 1'b0, "SRA_POS ");


            // 9. OR (4'b1000)
            check_op(4'b1000, 32'hF0F00000, 32'h00000F0F, 32'hF0F00F0F, 1'b0, "OR_OP   ");


            // 10. AND (4'b1001)
            check_op(4'b1001, 32'hFF00FF00, 32'h0F0F0F0F, 32'h0F000F00, 1'b0, "AND_OP  ");


            // Teste de código inválido (default -> deve zerar saída).
            check_op(4'b1111, 32'hFFFFFFFF, 32'hFFFFFFFF, 32'd0, 1'b1, "DEFAULT ");

        $display("=== SIMULACAO CONCLUIDA ===");
        $finish;
    end

endmodule
