# Multicycle MIPS CPU — Design Report

## Abstract

This project implements a multicycle MIPS processor in Verilog-2005. The CPU
uses a shared instruction/data memory and a hardwired finite-state machine to
reuse a single ALU, register file, and memory across several cycles per
instruction. The instruction subset covers arithmetic, logic, immediate,
memory, branch, jump, and subroutine operations. Verification uses directed,
self-checking Icarus Verilog testbenches.

## 1. Instruction Set

The implemented subset contains 21 instructions:

- R-type: `add`, `sub`, `and`, `or`, `xor`, `nor`, `slt`, `sll`, `srl`, `sra`, `jr`.
- I-type: `addi`, `andi`, `ori`, `lui`, `lw`, `sw`, `beq`, `bne`.
- J-type: `j`, `jal`.

`slt` is signed. `andi` and `ori` zero-extend their immediates; `addi`,
`lw`, `sw`, `beq`, and `bne` sign-extend theirs. `lui` places the immediate
in the upper 16 bits. `$0` is hardwired to zero. The design intentionally has
no branch delay slots, exceptions, overflow traps, or unaligned-access
exceptions.

## 2. Datapath

```mermaid
flowchart LR
    PC[PC] --> IM[Shared memory]
    IM --> IR[IR]
    IR --> CTL[Control FSM]
    IR --> RF[Register file]
    RF --> A[A latch]
    RF --> B[B latch]
    A --> ALU[ALU]
    B --> ALU
    IR --> ALU
    ALU --> ALUOut[ALUOut]
    ALUOut --> IM
    IM --> MDR[MDR]
    ALUOut --> RF
    MDR --> RF
    PC --> IM
```

The PC selects the instruction address during fetch. After decode, `ALUOut`
selects the data address for loads and stores. The register-file write port
selects `rd`, `rt`, or `$31`; the write-data mux selects `ALUOut`, `MDR`, or
the `jal` link value.

## 3. Control FSM

```mermaid
stateDiagram-v2
    direction LR
    [*] --> FETCH: reset

    state "FETCH — IR = Mem[PC], PC = PC + 4" as FETCH
    state "DECODE — A = RF[rs], B = RF[rt], decode opcode/funct" as DECODE
    state "EXEC — ALUOut = ALU(A, B or imm)" as EXEC
    state "MEMREAD — MDR = Mem[ALUOut]" as MEMREAD
    state "MEMWRITE — Mem[ALUOut] = B" as MEMWRITE
    state "WB — RF[dest] = ALUOut or MDR" as WB
    state "BRANCH — if taken, PC = branch_target" as BRANCH
    state "JUMP — PC = jump_target or A, jal writes $31" as JUMP

    FETCH --> DECODE
    DECODE --> EXEC: R-type, addi, andi, ori, lui, lw, sw, beq, bne
    DECODE --> JUMP: j, jal, jr
    DECODE --> FETCH: unknown opcode or funct (NOP)
    EXEC --> WB: R-type, addi, andi, ori, lui
    EXEC --> MEMREAD: lw
    EXEC --> MEMWRITE: sw
    EXEC --> BRANCH: beq, bne
    MEMREAD --> WB
    MEMWRITE --> FETCH
    WB --> FETCH
    BRANCH --> FETCH
    JUMP --> FETCH
```

Control is a hardwired Moore/Mealy mix: the state selects the cycle type, and
the instruction fields select the ALU operation and register destinations.
The branch state updates the PC only when the `beq`/`bne` condition is true.
The jump state selects the J-type target for `j`/`jal` or register `A` for
`jr`. `jal` writes the link value in the same cycle as the PC update.

## 4. Implementation Notes

- Clock: 10 ns period in the testbench.
- Reset: active-high, synchronous; PC and register file clear to zero.
- Memory: 1024 words, asynchronous read, synchronous write.
- Temporary registers: `IR`, `A`, `B`, `ALUOut`, `MDR`.
- ALU operations: AND, OR, ADD, SUB, signed SLT, SLL, SRL, SRA, LUI.
- ALU source A selects `A` normally and `B` for shift instructions, because
  shifts use `rt` as their source operand.

## 5. Verification

The regression is run with:

```powershell
.\run_tests.ps1
```

Unit tests check the ALU, register file, and memory independently. Thirteen CPU
programs check arithmetic, memory, branches, jumps, shifts, a loop,
unknown-opcode handling, and corner cases. The CPU testbench loads a program
with `$readmemh`, holds reset for two cycles, runs 500 cycles, and compares the
final register file and data memory against
expected values. A mismatch calls `$fatal`.

Test-to-instruction coverage:

| Instruction | Test |
|---|---|
| `add`, `sub`, `and`, `or`, `slt` | `arith` |
| `xor`, `nor` | `shift` |
| `addi` | `arith`, `mem`, `branch`, `jump`, `shift`, `loop` |
| `sll`, `srl` | `arith`, `shift` |
| `sra` | `shift` |
| `andi`, `ori`, `lui` | `shift` |
| `lw`, `sw` | `mem`, `loop` |
| `beq` | `branch`, halt loop |
| `bne` | `branch`, `loop` |
| `j` | `jump` |
| `jal`, `jr` | `jump` |
| `jr` to computed register | `jrreg` |
| nested `jal`/`jr` with saved `$ra` | `nested` |
| unknown opcode / `nop` | `invalid` |
| wrap, signed extremes, shift-by-31, `$0`, negative offsets | `corner` |
| writes to `$0` by multiple instruction types | `zero` |
| large positive/negative branch offsets | `branch_big` |
| reset after state changes | `reset` |

Waveforms can be captured with:

```powershell
vvp build/tb_mips.out +PROG=mips/jump.hex +TEST=jump +VCD=build/jump.vcd
gtkwave build/jump.vcd
```

Useful signals to inspect: `pc_out`, `state_out`, `dut.ir`, `dut.a`, `dut.b`,
`dut.aluout`, `dut.u_rf.regs[31]`, and `dut.u_mem.mem[256]`.

## 6. Limitations

- Simulation only; no board-level I/O or synthesis constraints.
- Word-addressed memory; no byte or halfword loads/stores.
- No pipeline, caches, hazard detection, or exceptions.
- Unknown opcodes are silently treated as no-ops.
- The fixed 500-cycle test budget is sufficient for the provided programs but
  is not a general-purpose termination mechanism.

## 7. Team Work Breakdown

| Member | Primary responsibility |
|---|---|
| A | Datapath Registers and Multiplexers |
| B | ALU |
| C | Register File |
| D | FSM |
| E | Instruction and Data Memory |

All members review the interfaces and contribute to the report. The intended
schedule is 15 weeks: specification and leaf modules in weeks 1–3, fetch/decode
and the first R-type program in weeks 4–5, memory/branch/jump in weeks 6–8,
the full ISA in week 9, system tests and debugging in weeks 10–12, and report,
regression, and demo preparation in weeks 13–15.
