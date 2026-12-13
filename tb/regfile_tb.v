`timescale 1ns / 1ps

module regfile_tb;

    // Entradas do DUT
    reg         CLK;
    reg         WE3;
    reg  [4:0]  A1;
    reg  [4:0]  A2;
    reg  [4:0]  A3;
    reg  [31:0] WD3;

    // Saídas do DUT
    wire [31:0] RD1;
    wire [31:0] RD2;

    // Instância do módulo RegFile
    regfile uut (
        .CLK(CLK),
        .WE3(WE3),
        .A1(A1),
        .A2(A2),
        .A3(A3),
        .WD3(WD3),
        .RD1(RD1),
        .RD2(RD2)
    );

    // Gerador de Clock: período de 10ns (sobe em 5, 15, 25... desce em 10, 20, 30...)
    always #5 CLK = ~CLK;

    initial begin
        $dumpfile("sim/regfile_wave.vcd");
        $dumpvars(0, regfile_tb);

        $display("=== INICIANDO TESTBENCH DO REGISTER FILE RV32I ===");

        // Estado inicial
        CLK = 0;
        WE3 = 0;
        A1  = 5'd0;
        A2  = 5'd0;
        A3  = 5'd0;
        WD3 = 32'd0;
        #2;

        // Teste 1: Escrever 0x12345678 no registrador x5 (WE3 = 1)
        WE3 = 1;
        A3  = 5'd5;
        WD3 = 32'h12345678;
        @(negedge CLK); // Aguarda a borda de descida onde a escrita ocorre
        #1;             // Pequeno atraso para leitura combinacional estabilizar

        A1 = 5'd5;
        #1;
        if (RD1 === 32'h12345678)
            $display("[OK]    Escrita/Leitura x5 -> RD1=0x%h", RD1);
        else
            $display("[FALHA] Escrita/Leitura x5 -> Obtido=0x%h | Esperado=0x12345678", RD1);


        // Teste 2: Escrever 0xCAFEBABE em x10 e ler x5 e x10 simultaneamente
        A3  = 5'd10;
        WD3 = 32'hCAFEBABE;
        @(negedge CLK);
        #1;

        A1 = 5'd5;
        A2 = 5'd10;
        #1;
        if (RD1 === 32'h12345678 && RD2 === 32'hCAFEBABE)
            $display("[OK]    Leitura dupla simultânea -> x5=0x%h | x10=0x%h", RD1, RD2);
        else
            $display("[FALHA] Leitura dupla -> RD1=0x%h RD2=0x%h", RD1, RD2);


        // Teste 3: Tentar sobrescrever x5 com WE3 = 0 (deve manter 0x12345678)
        WE3 = 0;
        A3  = 5'd5;
        WD3 = 32'hFFFFFFFF;
        @(negedge CLK);
        #1;

        A1 = 5'd5;
        #1;
        if (RD1 === 32'h12345678)
            $display("[OK]    Proteção WE3=0 mantida -> x5=0x%h", RD1);
        else
            $display("[FALHA] Proteção WE3=0 falhou -> x5=0x%h", RD1);


        // Teste 4: Tentar escrever em x0 com WE3 = 1 (x0 deve permanecer sempre 0)
        WE3 = 1;
        A3  = 5'd0;
        WD3 = 32'hDEADBEEF;
        @(negedge CLK);
        #1;

        A1 = 5'd0;
        A2 = 5'd0;
        #1;
        if (RD1 === 32'd0 && RD2 === 32'd0)
            $display("[OK]    Registrador x0 imutável -> RD1=0x%h RD2=0x%h", RD1, RD2);
        else
            $display("[FALHA] Registrador x0 alterado -> RD1=0x%h RD2=0x%h", RD1, RD2);

        $display("=== SIMULACAO CONCLUIDA ===");
        $finish;
    end

endmodule
