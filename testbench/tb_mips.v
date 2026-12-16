`timescale 1ns/1ps

module tb_mips;
    reg         clk, reset;
    wire [31:0] pc_out;
    wire [2:0]  state_out;
    reg  [1023:0] prog_file;
    reg  [255:0]  test_name;
    reg  [1023:0] vcd_file;
    integer       fail;
    integer       reset_at;

    mips_cpu dut (
        .clk(clk),
        .reset(reset),
        .pc_out(pc_out),
        .state_out(state_out)
    );

    always #5 clk = ~clk;

    task check_reg;
        input [4:0]  r;
        input [31:0] exp;
        begin
            if (dut.u_rf.regs[r] !== exp) begin
                fail = fail + 1;
                $display("FAIL %0s: r%0d=%h exp=%h pc=%h state=%0d",
                         test_name, r, dut.u_rf.regs[r], exp, pc_out, state_out);
            end
        end
    endtask

    task check_mem;
        input [9:0]  idx;
        input [31:0] exp;
        begin
            if (dut.u_mem.mem[idx] !== exp) begin
                fail = fail + 1;
                $display("FAIL %0s: mem[%0d]=%h exp=%h pc=%h state=%0d",
                         test_name, idx, dut.u_mem.mem[idx], exp, pc_out, state_out);
            end
        end
    endtask

    task check_reset;
        integer j;
        begin
            #1;
            if (pc_out !== 32'd0) begin
                fail = fail + 1;
                $display("FAIL %0s: reset pc=%h exp=0", test_name, pc_out);
            end
            if (state_out !== 3'd0) begin
                fail = fail + 1;
                $display("FAIL %0s: reset state=%0d exp=0", test_name, state_out);
            end
            for (j = 0; j < 32; j = j + 1) begin
                if (dut.u_rf.regs[j] !== 32'd0) begin
                    fail = fail + 1;
                    $display("FAIL %0s: reset r%0d=%h exp=0", test_name, j, dut.u_rf.regs[j]);
                end
            end
        end
    endtask

    initial begin
        clk = 0;
        reset = 1;
        fail = 0;
        if (!$value$plusargs("PROG=%s", prog_file))
            prog_file = "mips/arith.hex";
        if (!$value$plusargs("TEST=%s", test_name))
            test_name = "arith";
        if (!$value$plusargs("RESET_AT=%d", reset_at))
            reset_at = 50;
        if ($value$plusargs("VCD=%s", vcd_file)) begin
            $dumpfile(vcd_file);
            $dumpvars(0, tb_mips);
        end

        $readmemh(prog_file, dut.u_mem.mem);
        repeat (2) @(posedge clk);
        check_reset;
        reset = 0;
        if (test_name == "reset") begin
            repeat (reset_at) @(posedge clk);
            #1;
            if (pc_out === 32'd0) begin
                fail = fail + 1;
                $display("FAIL %0s: program did not advance before reset", test_name);
            end
            reset = 1;
            repeat (2) @(posedge clk);
            check_reset;
            reset = 0;
        end
        repeat (500) @(posedge clk);
        #1;

        if (test_name == "arith") begin
            check_reg(5'd8,  32'd10);
            check_reg(5'd9,  32'd3);
            check_reg(5'd10, 32'd13);
            check_reg(5'd11, 32'd7);
            check_reg(5'd12, 32'd2);
            check_reg(5'd13, 32'd11);
            check_reg(5'd14, 32'd1);
            check_reg(5'd15, 32'd0);
            check_reg(5'd16, 32'hFFFF_FFFF);
            check_reg(5'd17, 32'd1);
            check_reg(5'd18, 32'd48);
            check_reg(5'd19, 32'd12);
            check_reg(5'd20, 32'h0000_0400);
            check_mem(10'd256, 32'd13);
            check_mem(10'd257, 32'd7);
            check_mem(10'd258, 32'd2);
            check_mem(10'd259, 32'd11);
            check_mem(10'd260, 32'd1);
            check_mem(10'd261, 32'd0);
            check_mem(10'd262, 32'hFFFF_FFFF);
            check_mem(10'd263, 32'd1);
            check_mem(10'd264, 32'd48);
            check_mem(10'd265, 32'd12);
        end else if (test_name == "mem") begin
            check_reg(5'd10, 32'h0000_0123);
            check_reg(5'd12, 32'hFFFF_FFFB);
            check_reg(5'd13, 32'h0000_0123);
            check_reg(5'd14, 32'h0000_011E);
            check_reg(5'd15, 32'h0000_011E);
            check_mem(10'd256, 32'h0000_0123);
            check_mem(10'd257, 32'hFFFF_FFFB);
            check_mem(10'd258, 32'h0000_011E);
        end else if (test_name == "branch") begin
            check_reg(5'd10, 32'd10);
            check_reg(5'd11, 32'd20);
            check_reg(5'd12, 32'd30);
            check_reg(5'd13, 32'd40);
            check_reg(5'd14, 32'd50);
        end else if (test_name == "jump") begin
            check_reg(5'd8,  32'd6);
            check_reg(5'd9,  32'd7);
            check_reg(5'd10, 32'd0);
            check_reg(5'd11, 32'd8);
            check_reg(5'd31, 32'h0000_0008);
        end else if (test_name == "shift") begin
            check_reg(5'd8,  32'h1234_5678);
            check_reg(5'd9,  32'h0000_0078);
            check_reg(5'd10, 32'hFFFF_FFFF);
            check_reg(5'd11, 32'hFFFF_FFFF);
            check_reg(5'd12, 32'h0FFF_FFFF);
            check_reg(5'd13, 32'h0000_7800);
            check_reg(5'd14, 32'h0000_0078);
            check_reg(5'd15, 32'hEDCB_A987);
            check_reg(5'd24, 32'h1234_5600);
        end else if (test_name == "loop" || test_name == "reset") begin
            check_reg(5'd8,  32'd55);
            check_reg(5'd9,  32'd11);
            check_reg(5'd10, 32'd11);
            check_reg(5'd11, 32'h0000_0400);
            check_reg(5'd12, 32'd55);
            check_mem(10'd256, 32'd55);
        end else if (test_name == "invalid") begin
            check_reg(5'd0,  32'd0);
            check_reg(5'd8,  32'd1);
            check_reg(5'd9,  32'd2);
        end else if (test_name == "corner") begin
            check_reg(5'd0,  32'd0);
            check_reg(5'd8,  32'hFFFF_FFFF);
            check_reg(5'd9,  32'd0);
            check_reg(5'd10, 32'd1);
            check_reg(5'd11, 32'd1);
            check_reg(5'd12, 32'd0);
            check_reg(5'd13, 32'h8000_0000);
            check_reg(5'd14, 32'd1);
            check_reg(5'd15, 32'hFFFF_FFFF);
            check_reg(5'd16, 32'h0000_0404);
            check_reg(5'd17, 32'd0);
            check_reg(5'd18, 32'd1);
            check_mem(10'd256, 32'd0);
            check_mem(10'd257, 32'd1);
        end else if (test_name == "jrreg") begin
            check_reg(5'd8,  32'd16);
            check_reg(5'd9,  32'd7);
            check_reg(5'd10, 32'd0);
        end else if (test_name == "nested") begin
            check_reg(5'd8,  32'd11);
            check_reg(5'd9,  32'd10);
            check_reg(5'd10, 32'd20);
            check_reg(5'd16, 32'd8);
            check_reg(5'd31, 32'h0000_001C);
        end else if (test_name == "zero") begin
            check_reg(5'd0,  32'd0);
            check_reg(5'd8,  32'd1);
            check_reg(5'd9,  32'h0000_0400);
            check_reg(5'd10, 32'd2);
            check_mem(10'd256, 32'd1);
        end else if (test_name == "branch_big") begin
            check_reg(5'd8,  32'd1);
            check_reg(5'd9,  32'd2);
            check_reg(5'd10, 32'd3);
            check_reg(5'd11, 32'd0);
            check_reg(5'd12, 32'd4);
        end else begin
            fail = fail + 1;
            $display("FAIL unknown TEST=%0s", test_name);
        end

        if (fail != 0)
            $fatal(1, "FAIL tb_mips %0s: %0d checks failed", test_name, fail);
        $display("PASS tb_mips %0s", test_name);
        $finish;
    end
endmodule
