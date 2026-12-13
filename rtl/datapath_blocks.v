`timescale 1ns / 1ps

// Registrador com Reset Assíncrono (usado no PC)
module flopr #(
    parameter WIDTH = 32
    )(
        input  wire             CLK,
        input  wire             reset,
        input  wire [WIDTH-1:0] d,
        output reg  [WIDTH-1:0] q
    );

    always @(posedge CLK or posedge reset) begin
        if (reset) q <= {WIDTH{1'b0}};
        else       q <= d;
    end
endmodule


// Somador Combinacional de 32 bits (Usado em PC+4 e PCTarget)
module adder (
        input  wire [31:0] a,
        input  wire [31:0] b,
        output wire [31:0] y
    );

    assign y = a + b;
endmodule


// Multiplexador 2:1
module mux2 #(
    parameter WIDTH = 32
    )(
        input  wire [WIDTH-1:0] d0, d1,
        input  wire             s,
        output wire [WIDTH-1:0] y
    );

    assign y = s ? d1 : d0;
endmodule


// Multiplexador 3:1 (usado em PCSrc: PCPlus4, PCTarget, ALUResult)
module mux3 #(
    parameter WIDTH = 32
    )(
        input  wire [WIDTH-1:0] d0, d1, d2,
        input  wire [1:0]       s,
        output wire [WIDTH-1:0] y
    );

    assign y = s[1] ? d2 : (s[0] ? d1 : d0);
endmodule


// Multiplexador 4:1 (usado em ResultSrc: ALUResult, ReadData, PCPlus4, ImmExt)
module mux4 #(
    parameter WIDTH = 32
    )(
        input  wire [WIDTH-1:0] d0, d1, d2, d3,
        input  wire [1:0]       s,
        output wire [WIDTH-1:0] y
    );

    assign y = s[1] ? (s[0] ? d3 : d2) : (s[0] ? d1 : d0);
endmodule
