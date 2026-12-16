`timescale 1ns/1ps

module alu (
    input  [3:0]  op,
    input  [31:0] a,
    input  [31:0] b,
    input  [4:0]  shamt,
    output reg [31:0] y,
    output zero
);
    // Encodings 0,1,2,6,7,12 match the course MIPSALU; others are additions.
    localparam ALU_AND = 4'd0;
    localparam ALU_OR  = 4'd1;
    localparam ALU_ADD = 4'd2;
    localparam ALU_SLL = 4'd3;
    localparam ALU_SRL = 4'd4;
    localparam ALU_SRA = 4'd5;
    localparam ALU_SUB = 4'd6;
    localparam ALU_SLT = 4'd7;
    localparam ALU_LUI = 4'd8;
    localparam ALU_XOR = 4'd9;
    localparam ALU_NOR = 4'd12;

    assign zero = (y == 32'd0);

    always @(*) begin
        case (op)
            ALU_AND: y = a & b;
            ALU_OR:  y = a | b;
            ALU_ADD: y = a + b;
            ALU_SLL: y = a << shamt;
            ALU_SRL: y = a >> shamt;
            ALU_SRA: y = $signed(a) >>> shamt;
            ALU_SUB: y = a - b;
            ALU_SLT: y = ($signed(a) < $signed(b)) ? 32'd1 : 32'd0;
            ALU_LUI: y = {b[15:0], 16'b0};
            ALU_XOR: y = a ^ b;
            ALU_NOR: y = ~(a | b);
            default: y = 32'd0;
        endcase
    end
endmodule
