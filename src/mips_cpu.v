`timescale 1ns/1ps

module mips_cpu (
    input         clk,
    input         reset,
    output [31:0] pc_out,
    output [2:0]  state_out
);
    reg [31:0] pc;
    reg [31:0] ir;
    reg [31:0] a;
    reg [31:0] b;
    reg [31:0] aluout;
    reg [31:0] mdr;

    wire [31:0] mem_rdata;
    wire [31:0] rf_rd1;
    wire [31:0] rf_rd2;
    wire [31:0] alu_y;
    wire        alu_zero;

    wire        ir_write;
    wire        pc_write;
    wire        a_write;
    wire        b_write;
    wire        aluout_write;
    wire        mdr_write;
    wire        reg_write;
    wire        mem_write;
    wire        i_or_d;
    wire [1:0]  reg_dst;
    wire        alu_src_a;
    wire [1:0]  alu_src_b;
    wire [3:0]  alu_op;
    wire [1:0]  pc_src;
    wire [1:0]  wb_src;
    wire        branch_ne;
    wire [2:0]  state;

    wire [31:0] imm_sign = {{16{ir[15]}}, ir[15:0]};
    wire [31:0] imm_zero = {16'b0, ir[15:0]};
    wire [31:0] alu_a = alu_src_a ? b : a;
    wire [31:0] alu_b = (alu_src_b == 2'd0) ? b :
                        (alu_src_b == 2'd1) ? imm_sign : imm_zero;

    wire [31:0] branch_target = pc + {{14{ir[15]}}, ir[15:0], 2'b00};
    wire [31:0] jump_target   = {pc[31:28], ir[25:0], 2'b00};
    wire [31:0] mem_addr       = i_or_d ? aluout : pc;
    wire [31:0] wb_data        = (wb_src == 2'd0) ? aluout :
                                 (wb_src == 2'd1) ? mdr : pc;
    wire [4:0]  wa3            = (reg_dst == 2'd0) ? ir[20:16] :
                                 (reg_dst == 2'd1) ? ir[15:11] : 5'd31;
    wire        branch_taken   = branch_ne ? (aluout != 32'd0) : (aluout == 32'd0);

    assign pc_out    = pc;
    assign state_out = state;

    alu u_alu (
        .op(alu_op),
        .a(alu_a),
        .b(alu_b),
        .shamt(ir[10:6]),
        .y(alu_y),
        .zero(alu_zero)
    );

    regfile u_rf (
        .clk(clk),
        .reset(reset),
        .we3(reg_write),
        .ra1(ir[25:21]),
        .ra2(ir[20:16]),
        .wa3(wa3),
        .wd3(wb_data),
        .rd1(rf_rd1),
        .rd2(rf_rd2)
    );

    memory u_mem (
        .clk(clk),
        .addr(mem_addr),
        .wdata(b),
        .we(mem_write),
        .rdata(mem_rdata)
    );

    control_fsm u_control (
        .clk(clk),
        .reset(reset),
        .opcode(ir[31:26]),
        .funct(ir[5:0]),
        .ir_write(ir_write),
        .pc_write(pc_write),
        .a_write(a_write),
        .b_write(b_write),
        .aluout_write(aluout_write),
        .mdr_write(mdr_write),
        .reg_write(reg_write),
        .mem_write(mem_write),
        .i_or_d(i_or_d),
        .reg_dst(reg_dst),
        .alu_src_a(alu_src_a),
        .alu_src_b(alu_src_b),
        .alu_op(alu_op),
        .pc_src(pc_src),
        .wb_src(wb_src),
        .branch_ne(branch_ne),
        .state(state)
    );

    always @(posedge clk) begin
        if (reset) begin
            pc     <= 32'd0;
            ir     <= 32'd0;
            a      <= 32'd0;
            b      <= 32'd0;
            aluout <= 32'd0;
            mdr    <= 32'd0;
        end else begin
            if (ir_write)     ir     <= mem_rdata;
            if (a_write)      a      <= rf_rd1;
            if (b_write)      b      <= rf_rd2;
            if (aluout_write) aluout <= alu_y;
            if (mdr_write)    mdr    <= mem_rdata;

            if (pc_write) begin
                case (pc_src)
                    2'd0: pc <= pc + 32'd4;
                    2'd1: if (branch_taken) pc <= branch_target;
                    2'd2: pc <= jump_target;
                    2'd3: pc <= a;
                endcase
            end
        end
    end
endmodule
