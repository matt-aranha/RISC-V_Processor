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
        .DEPTH(256)
    ) dmem_inst (
        .CLK(CLK),
        .WE(MemWrite),
        .funct3(Instr[14:12]),
        .A(DataAdr),
        .WD(WriteData),
        .RD(ReadData)
    );

endmodule