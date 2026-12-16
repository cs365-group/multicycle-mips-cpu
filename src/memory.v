`timescale 1ns/1ps

module memory (
    input         clk,
    input  [31:0] addr,
    input  [31:0] wdata,
    input         we,
    output [31:0] rdata
);
    parameter MEM_WORDS = 1024;

    reg [31:0] mem [0:MEM_WORDS-1];

    assign rdata = mem[addr[11:2]];

    always @(posedge clk) begin
        if (we)
            mem[addr[11:2]] <= wdata;
    end
endmodule
