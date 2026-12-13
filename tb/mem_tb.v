`timescale 1ns / 1ps

module mem_tb;

    reg         CLK;
    reg         WE;
    reg  [2:0]  funct3;
    reg  [31:0] A;
    reg  [31:0] WD;
    wire [31:0] RD_dmem;
    wire [31:0] RD_imem;

    imem #(
        .DEPTH(256),
        .MEM_FILE("sw/program.hex")
    ) uut_imem (
        .A(A),
        .RD(RD_imem)
    );

    dmem #(
        .DEPTH(256)
    ) uut_dmem (
        .CLK(CLK),
        .WE(WE),
        .funct3(funct3),
        .A(A),
        .WD(WD),
        .RD(RD_dmem)
    );

    always #5 CLK = ~CLK;

    initial begin
        $dumpfile("sim/mem_wave.vcd");
        $dumpvars(0, mem_tb);

        $display("=== INICIANDO TESTBENCH DAS MEMORIAS (IMEM & DMEM) ===");

        CLK = 0; WE = 0; funct3 = 3'b010; A = 32'd0; WD = 32'd0;
        #2;


        // 1. Teste IMEM ($readmemh)
        A = 32'h00000000; #2;
        if (RD_imem === 32'h00500093) $display("[OK]    IMEM[0x00] = 0x%h", RD_imem);
        else                          $display("[FALHA] IMEM[0x00] = 0x%h", RD_imem);

        A = 32'h00000004; #2;
        if (RD_imem === 32'h00a00113) $display("[OK]    IMEM[0x04] = 0x%h", RD_imem);
        else                          $display("[FALHA] IMEM[0x04] = 0x%h", RD_imem);


        // 2. Teste SW e LW (Word completa) no endereço 0x10
        WE = 1; funct3 = 3'b010; A = 32'h00000010; WD = 32'h89ABCDEF;
        @(posedge CLK); #1;
        WE = 0; #2;
        if (RD_dmem === 32'h89ABCDEF) $display("[OK]    SW/LW  -> 0x%h", RD_dmem);
        else                          $display("[FALHA] SW/LW  -> 0x%h", RD_dmem);


        // 3. Teste LB vs LBU (Byte negativo 0x89 no byte 3 -> endereço 0x13)
        A = 32'h00000013;
        funct3 = 3'b000; #2; // lb (com sinal -> 0xFFFFFF89)
        if (RD_dmem === 32'hFFFFFF89) $display("[OK]    LB     -> 0x%h (extensao de sinal)", RD_dmem);
        else                          $display("[FALHA] LB     -> 0x%h", RD_dmem);

        funct3 = 3'b100; #2; // lbu (sem sinal -> 0x00000089)
        if (RD_dmem === 32'h00000089) $display("[OK]    LBU    -> 0x%h (extensao de zero)", RD_dmem);
        else                          $display("[FALHA] LBU    -> 0x%h", RD_dmem);


        // 4. Teste LH vs LHU (Halfword superior 0x89AB -> endereço 0x12)
        A = 32'h00000012;
        funct3 = 3'b001; #2; // lh (com sinal -> 0xFFFF89AB)
        if (RD_dmem === 32'hFFFF89AB) $display("[OK]    LH     -> 0x%h (extensao de sinal)", RD_dmem);
        else                          $display("[FALHA] LH     -> 0x%h", RD_dmem);

        funct3 = 3'b101; #2; // lhu (sem sinal -> 0x000089AB)
        if (RD_dmem === 32'h000089AB) $display("[OK]    LHU    -> 0x%h (extensao de zero)", RD_dmem);
        else                          $display("[FALHA] LHU    -> 0x%h", RD_dmem);


        // 5. Teste SB (Sobrescrever apenas o byte 1 -> endereço 0x11 com 0x55)
        WE = 1; funct3 = 3'b000; A = 32'h00000011; WD = 32'h00000055;
        @(posedge CLK); #1;
        WE = 0; funct3 = 3'b010; A = 32'h00000010; #2;
        if (RD_dmem === 32'h89AB55EF) $display("[OK]    SB     -> Palavra atualizada para 0x%h", RD_dmem);
        else                          $display("[FALHA] SB     -> Obtido 0x%h (Esperado 0x89AB55EF)", RD_dmem);


        // 6. Teste SH (Sobrescrever a meia-palavra inferior -> endereço 0x10 com 0x1234)
        WE = 1; funct3 = 3'b001; A = 32'h00000010; WD = 32'h00001234;
        @(posedge CLK); #1;
        WE = 0; funct3 = 3'b010; A = 32'h00000010; #2;
        if (RD_dmem === 32'h89AB1234) $display("[OK]    SH     -> Palavra atualizada para 0x%h", RD_dmem);
        else                          $display("[FALHA] SH     -> Obtido 0x%h (Esperado 0x89AB1234)", RD_dmem);

        $display("=== SIMULACAO CONCLUIDA ===");
        $finish;
    end

endmodule
