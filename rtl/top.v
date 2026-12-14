`timescale 1ns / 1ps

module top #(
    parameter MEM_FILE = "sw/program.hex"
    )(
    
    input  wire        CLK,
    input  wire        reset,
    output wire [31:0] WriteData,
    output wire [31:0] DataAdr,
    output wire        MemWrite
    );

    wire [31:0] PC, Instr, ReadData;

    // Mapa de memoria: RAM em 0x0000_0000-0x0000_0FFF; E/S mapeada em memoria em 0x1xxx_xxxx
    //   0x1000_0000 : saida de caractere (putchar)   0x1000_0004 : parada da simulacao
    // Escritas na regiao de E/S NAO vao para a RAM (sao observadas pelo testbench / futuro hardware de E/S)
    wire io_sel = (DataAdr[31:28] == 4'h1);

    riscv_single_cycle rv32i (
        .CLK(CLK),
        .reset(reset),
        .PC(PC),
        .Instr(Instr),
        .MemWrite(MemWrite),
        .ALUResult(DataAdr),
        .WriteData(WriteData),
        .ReadData(ReadData)
    );

    imem #(
        .DEPTH(256),
        .MEM_FILE(MEM_FILE)
    ) imem_inst (
        .A(PC),
        .RD(Instr)
    );

    dmem #(
        .DEPTH(1024)   // 4 KB de RAM: tela[32][64] (2 KB) + pilha
    ) dmem_inst (
        .CLK(CLK),
        .WE(MemWrite & ~io_sel),
        .funct3(Instr[14:12]),
        .A(DataAdr),
        .WD(WriteData),
        .RD(ReadData)
    );

endmodule
