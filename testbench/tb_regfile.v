`timescale 1ns/1ps

module tb_regfile;
    reg         clk, reset, we3;
    reg  [4:0]  ra1, ra2, wa3;
    reg  [31:0] wd3;
    wire [31:0] rd1, rd2;
    integer     fail;

    regfile dut (
        .clk(clk), .reset(reset), .we3(we3),
        .ra1(ra1), .ra2(ra2), .wa3(wa3), .wd3(wd3),
        .rd1(rd1), .rd2(rd2)
    );

    always #5 clk = ~clk;

    task check_read;
        input [4:0] r1, r2;
        input [31:0] e1, e2;
        begin
            ra1 = r1; ra2 = r2; #1;
            if (rd1 !== e1 || rd2 !== e2) begin
                fail = fail + 1;
                $display("FAIL regfile read r%0d=%h exp=%h r%0d=%h exp=%h",
                         r1, rd1, e1, r2, rd2, e2);
            end
        end
    endtask

    initial begin
        clk = 0; reset = 1; we3 = 0; ra1 = 0; ra2 = 0; wa3 = 0; wd3 = 0;
        fail = 0;
        @(posedge clk); #1;
        reset = 0;

        we3 = 1; wa3 = 5'd1; wd3 = 32'h1111_1111; @(posedge clk); #1;
        we3 = 1; wa3 = 5'd2; wd3 = 32'h2222_2222; @(posedge clk); #1;
        we3 = 1; wa3 = 5'd0; wd3 = 32'hFFFF_FFFF; @(posedge clk); #1;
        we3 = 0;

        check_read(5'd1, 5'd2, 32'h1111_1111, 32'h2222_2222);
        check_read(5'd0, 5'd0, 32'd0, 32'd0);
        check_read(5'd2, 5'd1, 32'h2222_2222, 32'h1111_1111);

        we3 = 0; wa3 = 5'd3; wd3 = 32'h3333_3333; @(posedge clk); #1;
        check_read(5'd3, 5'd3, 32'd0, 32'd0);

        we3 = 1; wa3 = 5'd3; wd3 = 32'h3333_3333; @(posedge clk); #1;
        we3 = 0;
        check_read(5'd3, 5'd3, 32'h3333_3333, 32'h3333_3333);

        reset = 1; @(posedge clk); #1; reset = 0;
        check_read(5'd1, 5'd2, 32'd0, 32'd0);
        check_read(5'd3, 5'd3, 32'd0, 32'd0);

        if (fail != 0)
            $fatal(1, "FAIL tb_regfile: %0d checks failed", fail);
        $display("PASS tb_regfile");
        $finish;
    end
endmodule
