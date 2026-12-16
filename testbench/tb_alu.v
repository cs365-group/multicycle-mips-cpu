`timescale 1ns/1ps

module tb_alu;
    reg  [3:0]  op;
    reg  [31:0] a, b;
    reg  [4:0]  shamt;
    wire [31:0] y;
    wire        zero;
    integer     fail;

    alu dut (.op(op), .a(a), .b(b), .shamt(shamt), .y(y), .zero(zero));

    task check;
        input [3:0]  op_i;
        input [31:0] a_i, b_i;
        input [4:0]  shamt_i;
        input [31:0] exp;
        begin
            op = op_i; a = a_i; b = b_i; shamt = shamt_i; #1;
            if (y !== exp) begin
                fail = fail + 1;
                $display("FAIL alu op=%0d a=%h b=%h shamt=%0d y=%h exp=%h",
                         op_i, a_i, b_i, shamt_i, y, exp);
            end
            if (zero !== (exp == 32'd0)) begin
                fail = fail + 1;
                $display("FAIL alu zero op=%0d exp=%h zero=%b", op_i, exp, zero);
            end
        end
    endtask

    initial begin
        fail = 0;
        check(4'd0,  32'hF0F0_F0F0, 32'h0FF0_0FF0, 5'd0, 32'h00F0_00F0);
        check(4'd1,  32'hF0F0_F0F0, 32'h0FF0_0FF0, 5'd0, 32'hFFF0_FFF0);
        check(4'd9,  32'hF0F0_F0F0, 32'h0FF0_0FF0, 5'd0, 32'hFF00_FF00);
        check(4'd9,  32'hDEAD_BEEF, 32'hDEAD_BEEF, 5'd0, 32'd0);
        check(4'd2,  32'd5,          32'd7,          5'd0, 32'd12);
        check(4'd2,  32'hFFFF_FFFF,  32'd1,          5'd0, 32'd0);
        check(4'd6,  32'd10,         32'd3,          5'd0, 32'd7);
        check(4'd6,  32'd3,          32'd10,         5'd0, 32'hFFFF_FFF9);
        check(4'd6,  32'd0,          32'd1,          5'd0, 32'hFFFF_FFFF);
        check(4'd7,  32'd3,          32'd10,         5'd0, 32'd1);
        check(4'd7,  32'd10,         32'd3,          5'd0, 32'd0);
        check(4'd7,  32'hFFFF_FFFF,  32'd0,          5'd0, 32'd1); // signed -1 < 0
        check(4'd7,  32'd0,          32'hFFFF_FFFF,  5'd0, 32'd0);
        check(4'd7,  32'h8000_0000,  32'h7FFF_FFFF,  5'd0, 32'd1); // INT_MIN < INT_MAX
        check(4'd7,  32'h8000_0000,  32'h8000_0000,  5'd0, 32'd0); // equal
        check(4'd3,  32'h0000_0001,  32'd0,          5'd31, 32'h8000_0000);
        check(4'd4,  32'h8000_0000,  32'd0,          5'd31, 32'h0000_0001);
        check(4'd4,  32'hFFFF_FFFF,  32'd0,          5'd0, 32'hFFFF_FFFF);
        check(4'd5,  32'h8000_0000,  32'd0,          5'd4, 32'hF800_0000);
        check(4'd5,  32'h8000_0000,  32'd0,          5'd31, 32'hFFFF_FFFF);
        check(4'd5,  32'hFFFF_FFFF,  32'd0,          5'd0, 32'hFFFF_FFFF);
        check(4'd3,  32'h1234_5678,  32'd0,          5'd0, 32'h1234_5678);
        check(4'd8,  32'd0,          32'h0000_1234,  5'd0, 32'h1234_0000);
        check(4'd8,  32'd0,          32'h0000_FFFF,  5'd0, 32'hFFFF_0000);
        check(4'd12, 32'hF0F0_F0F0,  32'h0F0F_0F0F,  5'd0, 32'h0000_0000);
        check(4'd15, 32'hDEAD_BEEF,  32'd1,          5'd0, 32'd0);
        if (fail != 0)
            $fatal(1, "FAIL tb_alu: %0d checks failed", fail);
        $display("PASS tb_alu");
        $finish;
    end
endmodule
