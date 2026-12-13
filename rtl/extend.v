`timescale 1ns / 1ps

module extend (
    input wire [31:7] Instr,
    input wire [2:0]  ImmSrc,
    output reg [31:0] ImmExt
    );

    // MUX 5:1
    always @(*) begin
        case (ImmSrc)
            // I-Type: imediato de 12 bits com extensão de sinal.
            3'b000: ImmExt = {{20{Instr[31]}}, Instr[31:20]};  

            // S-Type: imediato de 12 bits dividido em [31:25] e [11:7] com extensão de sinal.
            3'b001: ImmExt ={{20{Instr[31]}}, Instr[31:25], Instr[11:7]};

            // B-Type: imediato de 13 bits (bit 0 implícitito = 0) com extensão de sinal.
            3'b010: ImmExt = {{20{Instr[31]}}, Instr[7], Instr[30:25], Instr[11:8], 1'b0};

            // J-Type: imediato de 21 bits (bit 0 implícito = 0) com extensão de sinal.
            3'b011: ImmExt = {{12{Instr[31]}}, Instr[19:12], Instr[20], Instr[30:21], 1'b0};

            // U-Type: imediato superior de 20 bits deslocado para [31:12] (12 bits inferiores zerados).
            3'b100: ImmExt = {Instr[31:12], 12'b0};
            
            default: ImmExt = 32'b0; 
        endcase
    end

endmodule
