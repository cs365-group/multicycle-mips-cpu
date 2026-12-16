`timescale 1ns/1ps

module tb_memory;
    reg         clk, we;
    reg  [31:0] addr, wdata;
    wire [31:0] rdata;
    integer     fail;

    memory dut (.clk(clk), .addr(addr), .wdata(wdata), .we(we), .rdata(rdata));

    always #5 clk = ~clk;

    task check_read;
        input [31:0] a_i;
        input [31:0] exp;
        begin
            addr = a_i; #1;
            if (rdata !== exp) begin
                fail = fail + 1;
                $display("FAIL memory addr=%h rdata=%h exp=%h", a_i, rdata, exp);
            end
        end
    endtask

    initial begin
        clk = 0; we = 0; addr = 0; wdata = 0; fail = 0;

        addr = 32'h0000_0400; wdata = 32'hDEAD_BEEF; we = 1;
        @(posedge clk); #1;
        we = 0;
        check_read(32'h0000_0400, 32'hDEAD_BEEF);
        check_read(32'h0000_0401, 32'hDEAD_BEEF); // low address bits ignored
        check_read(32'h0000_1400, 32'hDEAD_BEEF); // 4 KB address wrap
        check_read(32'h0000_2402, 32'hDEAD_BEEF); // another 4 KB alias

        addr = 32'h0000_0404; wdata = 32'h0000_0001; we = 1;
        @(posedge clk); #1;
        we = 0;
        check_read(32'h0000_0404, 32'h0000_0001);
        check_read(32'h0000_0400, 32'hDEAD_BEEF);

        addr = 32'h0000_0400; wdata = 32'hFFFF_FFFF; we = 0;
        @(posedge clk); #1;
        check_read(32'h0000_0400, 32'hDEAD_BEEF);

        if (fail != 0)
            $fatal(1, "FAIL tb_memory: %0d checks failed", fail);
        $display("PASS tb_memory");
        $finish;
    end
endmodule
