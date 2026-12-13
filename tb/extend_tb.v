`timescale 1ns / 1ps

module extend_tb;

    // Entradas do DUT.
    reg  [31:0] Instr_full;     // Palavra completa de 32 bits. Pegaremos somente [31:7].
    reg  [2:0]  ImmSrc;

    // Saída do DUT.
    wire [31:0] ImmExt;

    // Instância do módulo Extend.
    extend uut (
        .Instr(Instr_full[31:7]),
        .ImmSrc(ImmSrc),
        .ImmExt(ImmExt)
    );


    // Task auxiliar para aplicar estímulos, aguardar propagação e validar o resultado.
    task check_imm;
        input [2:0]    src;
        input [31:0]   inst;
        input [31:0]   exp_imm;
        input [63:0]   test_name;
        begin
            ImmSrc     = src;
            Instr_full = inst;
            #10;

            if (ImmExt !== exp_imm) begin
                $display("[FALHA] %s | ImmSrc=%b | Instr=0x%h | Obtido: 0x%h | Esperado: 0x%h",
                         test_name, src, inst, ImmExt, exp_imm);
            end else begin
                $display("[OK]    %s | Instr=0x%h -> ImmExt=0x%h (%0d)",
                         test_name, inst, ImmExt, $signed(ImmExt));
            end
        end
    endtask

    initial begin
        $dumpfile("sim/extend_wave.vcd");
        $dumpvars(0, extend_tb);

        $display("=== INICIANDO TESTBENCH DO EXTENSOR DE SINAL (RV32I) ===");

        // 1. I-Type (3'b000)
        // addi x1, x2, 10 -> imm = 12'd10 (0x00A) -> 0x00A10093
        check_imm(3'b000, 32'h00A10093, 32'd10,  "I_POS   ");
        // addi x1, x2, -16 -> imm = -16 (0xFF0) -> 0xFF010093
        check_imm(3'b000, 32'hFF010093, -32'd16, "I_NEG   ");

        // 2. S-Type (3'b001)
        // sw x2, 12(x1) -> imm[11:5]=7'b0000000, imm[4:0]=5'b01100 -> 0x0020A623
        check_imm(3'b001, 32'h0020A623, 32'd12,  "S_POS   ");
        // sw x2, -4(x1) -> imm = 12'hFFC -> imm[11:5]=7'b1111111, imm[4:0]=5'b11100 -> 0xFE20AE23
        check_imm(3'b001, 32'hFE20AE23, -32'd4,  "S_NEG   ");

        // 3. B-Type (3'b010)
        // beq x1, x2, +8 -> imm = 13'd8 -> bit[12]=0, bit[11]=0, [10:5]=0, [4:1]=4 -> 0x00208463
        check_imm(3'b010, 32'h00208463, 32'd8,   "B_POS   ");
        // beq x1, x2, -8 -> imm = -8 (13'h1FF8) -> bit[12]=1, bit[11]=1, [10:5]=6'h3F, [4:1]=4'hC -> 0xFE208CE3
        check_imm(3'b010, 32'hFE208CE3, -32'd8,  "B_NEG   ");

        // 4. J-Type (3'b011)
        // jal x1, +16 -> imm = 21'd16 -> [20]=0, [10:1]=10'd8, [11]=0, [19:12]=0 -> 0x010000EF
        check_imm(3'b011, 32'h010000EF, 32'd16,  "J_POS   ");
        // jal x1, -4 -> imm = -4 (21'h1FFFFC) -> todos os bits de imediato = 1, exceto bit[1] = 0 -> 0xFFDFF0EF
        check_imm(3'b011, 32'hFFDFF0EF, -32'd4,  "J_NEG   ");

        // 5. U-Type (3'b100)
        // lui x1, 0x12345 -> ImmExt = 0x12345000 -> 0x123450B7
        check_imm(3'b100, 32'h123450B7, 32'h12345000, "U_TYPE  ");

        // Default
        check_imm(3'b111, 32'hFFFFFFFF, 32'd0,        "DEFAULT ");

        $display("=== SIMULACAO CONCLUIDA ===");
        $finish;
    end

endmodule
