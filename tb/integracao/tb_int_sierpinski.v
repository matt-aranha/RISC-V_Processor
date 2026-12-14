`timescale 1ns / 1ps

// Executa sw/sierpinski.hex no processador de ciclo unico.
//   - Escrita de 1 byte em 0x10000000 -> caractere (putchar): impresso no console e em sim/sierpinski_out.txt
//   - Escrita em 0x10000004           -> parada: imprime estatisticas e termina
module tb_int_sierpinski;

    reg         CLK;
    reg         reset;
    wire [31:0] WriteData;
    wire [31:0] DataAdr;
    wire        MemWrite;

    integer fd;
    integer ciclos;
    integer chars;

    top #(.MEM_FILE("sw/sierpinski.hex")) uut (
        .CLK(CLK), .reset(reset),
        .WriteData(WriteData), .DataAdr(DataAdr), .MemWrite(MemWrite)
    );

    always #5 CLK = ~CLK;   // 100 MHz

    initial begin
        $dumpfile("sim/sierpinski.vcd");
        $dumpvars(0, tb_int_sierpinski);
        fd     = $fopen("sim/sierpinski_out.txt", "w");
        CLK    = 0;
        reset  = 1;
        ciclos = 0;
        chars  = 0;
        #22 reset = 0;
    end

    // Em ciclo unico, 1 ciclo de clock = 1 instrucao executada
    always @(posedge CLK) begin
        if (!reset) begin
            ciclos = ciclos + 1;

            if (^uut.Instr === 1'bx) begin
                $display("[ERRO] instrucao com X em PC = 0x%08h", uut.PC);
                $finish;
            end

            if (MemWrite && DataAdr == 32'h10000000) begin
                $write("%c", WriteData[7:0]);
                $fwrite(fd, "%c", WriteData[7:0]);
                chars = chars + 1;
            end

            if (MemWrite && DataAdr == 32'h10000004) begin
                $fclose(fd);
                $display("[OK] Execucao concluida: %0d instrucoes (ciclos), %0d caracteres impressos, retorno de main = %0d",
                         ciclos, chars, WriteData);
                $finish;
            end
        end
    end

    // Timeout de seguranca (2 ms = 200000 ciclos)
    initial begin
        #2000000;
        $display("[TIMEOUT] programa nao terminou");
        $finish;
    end

endmodule
