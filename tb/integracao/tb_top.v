`timescale 1ns / 1ps

module tb_top;

    reg         CLK;
    reg         reset;
    wire [31:0] WriteData;
    wire [31:0] DataAdr;
    wire        MemWrite;

    top #(
        .MEM_FILE("sw/program.hex")
    ) uut (
        .CLK(CLK),
        .reset(reset),
        .WriteData(WriteData),
        .DataAdr(DataAdr),
        .MemWrite(MemWrite)
    );

    // Clock de 100 MHz (período = 10ns)
    always #5 CLK = ~CLK;

    initial begin
        $dumpfile("sim/riscv_single_wave.vcd");
        $dumpvars(0, tb_top);

        $display("=== INICIANDO SIMULACAO DO PROCESSADOR RV32I CICLO UNICO ===");

        CLK   = 0;
        reset = 1;
        #22;
        reset = 0; // Libera o processador após duas bordas de clock
    end

    // Monitora escritas na Data Memory a cada borda de subida do clock
    always @(posedge CLK) begin
        if (!reset && MemWrite) begin
            $display("[MEM WRITE] PC=0x%h | Endereco=%0d (0x%h) | Dado=%0d (0x%h)",
                     uut.PC, DataAdr, DataAdr, WriteData, WriteData);

            // Verifica condição de sucesso do programa de teste
            if (DataAdr === 32'd100 && WriteData === 32'd25) begin
                $display("=== SUCESSO! O programa executou todas as instrucoes e escreveu 25 no endereco 100! ===");
                #20;
                $finish;
            end else if (DataAdr !== 32'd96) begin
                $display("[FALHA] Escrita inesperada na memoria!");
                #20;
                $finish;
            end
        end
    end

    // Timeout de segurança caso o programa entre em loop infinito
    initial begin
        #1000;
        $display("[TIMEOUT] Simulacao encerrada apos 1000ns sem atingir a condicao final.");
        $finish;
    end

endmodule
