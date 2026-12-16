`timescale 1ns/1ps

module control_fsm (
    input         clk,
    input         reset,
    input  [5:0]  opcode,
    input  [5:0]  funct,
    output reg        ir_write,
    output reg        pc_write,
    output reg        a_write,
    output reg        b_write,
    output reg        aluout_write,
    output reg        mdr_write,
    output reg        reg_write,
    output reg        mem_write,
    output reg        i_or_d,
    output reg [1:0]  reg_dst,
    output reg        alu_src_a,
    output reg [1:0]  alu_src_b,
    output reg [3:0]  alu_op,
    output reg [1:0]  pc_src,
    output reg [1:0]  wb_src,
    output reg        branch_ne,
    output reg [2:0]  state
);
    localparam S_FETCH    = 3'd0;
    localparam S_DECODE   = 3'd1;
    localparam S_EXEC     = 3'd2;
    localparam S_MEMREAD  = 3'd3;
    localparam S_MEMWRITE = 3'd4;
    localparam S_WB       = 3'd5;
    localparam S_BRANCH   = 3'd6;
    localparam S_JUMP     = 3'd7;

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

    localparam PC_PLUS4 = 2'd0;
    localparam PC_BRANCH = 2'd1;
    localparam PC_JUMP = 2'd2;
    localparam PC_REG_A = 2'd3;

    localparam REG_RT = 2'd0;
    localparam REG_RD = 2'd1;
    localparam REG_31 = 2'd2;

    localparam WB_ALU = 2'd0;
    localparam WB_MDR = 2'd1;
    localparam WB_PC  = 2'd2;

    reg [2:0] next_state;

    always @(posedge clk) begin
        if (reset)
            state <= S_FETCH;
        else
            state <= next_state;
    end

    always @(*) begin
        next_state    = state;
        ir_write      = 1'b0;
        pc_write      = 1'b0;
        a_write       = 1'b0;
        b_write       = 1'b0;
        aluout_write  = 1'b0;
        mdr_write     = 1'b0;
        reg_write     = 1'b0;
        mem_write     = 1'b0;
        i_or_d        = 1'b0;
        reg_dst       = REG_RT;
        alu_src_a     = 1'b0;
        alu_src_b     = 2'd0;
        alu_op        = ALU_ADD;
        pc_src        = PC_PLUS4;
        wb_src        = WB_ALU;
        branch_ne     = 1'b0;

        case (state)
            S_FETCH: begin
                ir_write   = 1'b1;
                pc_write   = 1'b1;
                pc_src     = PC_PLUS4;
                i_or_d     = 1'b0;
                next_state = S_DECODE;
            end

            S_DECODE: begin
                a_write = 1'b1;
                b_write = 1'b1;
                i_or_d  = 1'b1;

                case (opcode)
                    6'h00: begin
                        case (funct)
                            6'h00, 6'h02, 6'h03, 6'h20, 6'h22,
                            6'h24, 6'h25, 6'h26, 6'h27, 6'h2a: next_state = S_EXEC;
                            6'h08:              next_state = S_JUMP;
                            default:            next_state = S_FETCH;
                        endcase
                    end
                    6'h08, 6'h0c, 6'h0d, 6'h0f,
                    6'h23, 6'h2b, 6'h04, 6'h05: next_state = S_EXEC;
                    6'h02, 6'h03:                next_state = S_JUMP;
                    default:                     next_state = S_FETCH;
                endcase
            end

            S_EXEC: begin
                aluout_write = 1'b1;
                i_or_d       = 1'b1;

                case (opcode)
                    6'h00: begin
                        alu_src_b = 2'd0;
                        case (funct)
                            6'h20:  alu_op = ALU_ADD;
                            6'h22:  alu_op = ALU_SUB;
                            6'h24:  alu_op = ALU_AND;
                            6'h25:  alu_op = ALU_OR;
                            6'h26:  alu_op = ALU_XOR;
                            6'h27:  alu_op = ALU_NOR;
                            6'h2a:  alu_op = ALU_SLT;
                            6'h00: begin alu_op = ALU_SLL; alu_src_a = 1'b1; end
                            6'h02: begin alu_op = ALU_SRL; alu_src_a = 1'b1; end
                            6'h03: begin alu_op = ALU_SRA; alu_src_a = 1'b1; end
                            default: alu_op = ALU_ADD;
                        endcase
                    end
                    6'h08: begin alu_op = ALU_ADD; alu_src_b = 2'd1; end // addi
                    6'h0c: begin alu_op = ALU_AND; alu_src_b = 2'd2; end // andi
                    6'h0d: begin alu_op = ALU_OR;  alu_src_b = 2'd2; end // ori
                    6'h0f: begin alu_op = ALU_LUI; alu_src_b = 2'd2; end // lui
                    6'h23: begin alu_op = ALU_ADD; alu_src_b = 2'd1; end // lw
                    6'h2b: begin alu_op = ALU_ADD; alu_src_b = 2'd1; end // sw
                    6'h04: begin alu_op = ALU_SUB; alu_src_b = 2'd0; end // beq
                    6'h05: begin alu_op = ALU_SUB; alu_src_b = 2'd0; end // bne
                    default: begin alu_op = ALU_ADD; alu_src_b = 2'd0; end
                endcase

                case (opcode)
                    6'h23:            next_state = S_MEMREAD;
                    6'h2b:            next_state = S_MEMWRITE;
                    6'h04, 6'h05:     next_state = S_BRANCH;
                    default:          next_state = S_WB;
                endcase
            end

            S_MEMREAD: begin
                mdr_write  = 1'b1;
                i_or_d     = 1'b1;
                next_state = S_WB;
            end

            S_MEMWRITE: begin
                mem_write  = 1'b1;
                i_or_d     = 1'b1;
                next_state = S_FETCH;
            end

            S_WB: begin
                reg_write = 1'b1;
                i_or_d    = 1'b1;
                if (opcode == 6'h00) begin
                    reg_dst = REG_RD;
                    wb_src  = WB_ALU;
                end else if (opcode == 6'h23) begin
                    reg_dst = REG_RT;
                    wb_src  = WB_MDR;
                end else begin
                    reg_dst = REG_RT;
                    wb_src  = WB_ALU;
                end
                next_state = S_FETCH;
            end

            S_BRANCH: begin
                pc_write   = 1'b1;
                pc_src     = PC_BRANCH;
                i_or_d     = 1'b1;
                branch_ne  = (opcode == 6'h05);
                next_state = S_FETCH;
            end

            S_JUMP: begin
                pc_write = 1'b1;
                i_or_d   = 1'b1;
                if (opcode == 6'h03) begin          // jal
                    pc_src   = PC_JUMP;
                    reg_write = 1'b1;
                    reg_dst   = REG_31;
                    wb_src    = WB_PC;
                end else if (opcode == 6'h02) begin // j
                    pc_src = PC_JUMP;
                end else begin                      // jr
                    pc_src = PC_REG_A;
                end
                next_state = S_FETCH;
            end

            default: next_state = S_FETCH;
        endcase
    end
endmodule
