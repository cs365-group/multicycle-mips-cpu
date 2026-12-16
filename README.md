# Multicycle MIPS CPU

MIPS CPU đa chu kỳ (multicycle) viết bằng Verilog-2005, dùng chung một bộ nhớ
1024 word cho instruction và data, điều khiển bằng FSM cứng 8 trạng thái.
Dự án chạy mô phỏng với Icarus Verilog và xem sóng với GTKWave.

## Overview

- CPU multicycle MIPS, mỗi lệnh mất từ 3 đến 5 chu kỳ tùy loại.
- Bộ nhớ hợp nhất 4 KB (1024 word x 32 bit), đọc bất đồng bộ, ghi đồng bộ.
- 8 trạng thái FSM: `FETCH`, `DECODE`, `EXEC`, `MEMREAD`, `MEMWRITE`, `WB`,
  `BRANCH`, `JUMP`.
- Thanh ghi tạm giữa các chu kỳ: `IR`, `A`, `B`, `ALUOut`, `MDR`.
- 32 thanh ghi 32 bit, `$0` luôn bằng 0.
- Hỗ trợ 21 lệnh thuộc R-type, I-type, J-type.
- Có regression script chạy toàn bộ unit test và 13 chương trình MIPS.

## Team member, GitHub và phân công

| Member | Phân công |
|---|---|
| A | Datapath Registers and Multiplexers |
| B | ALU |
| C | Register File |
| D | FSM |
| E | Instruction and Data Memory |

## MIPS instruction

| Format | Instructions |
|---|---|
| R-type | `add` `sub` `and` `or` `xor` `nor` `slt` `sll` `srl` `sra` `jr` |
| I-type | `addi` `andi` `ori` `lui` `lw` `sw` `beq` `bne` |
| J-type | `j` `jal` |

Encoding:

| Instruction | Opcode | Funct |
|---|---|---|
| `add` | `0x00` | `0x20` |
| `sub` | `0x00` | `0x22` |
| `and` | `0x00` | `0x24` |
| `or` | `0x00` | `0x25` |
| `xor` | `0x00` | `0x26` |
| `nor` | `0x00` | `0x27` |
| `slt` | `0x00` | `0x2a` |
| `sll` | `0x00` | `0x00` |
| `srl` | `0x00` | `0x02` |
| `sra` | `0x00` | `0x03` |
| `jr` | `0x00` | `0x08` |
| `addi` | `0x08` | - |
| `andi` | `0x0c` | - |
| `ori` | `0x0d` | - |
| `lui` | `0x0f` | - |
| `beq` | `0x04` | - |
| `bne` | `0x05` | - |
| `lw` | `0x23` | - |
| `sw` | `0x2b` | - |
| `j` | `0x02` | - |
| `jal` | `0x03` | - |

- `nop` tương đương `sll $0,$0,0`.
- Ghi vào `$0` bị bỏ qua.
- `slt` so sánh có dấu; `andi`/`ori` zero-extend immediate; `addi`, `lw`,
  `sw`, `beq`, `bne` sign-extend immediate.
- Không có branch delay slot, exception, overflow trap, byte/halfword access,
  multiply/divide hay syscall.

## Architecture

FSM multicycle:

| State | Action | Next |
|---|---|---|
| `FETCH` | `IR <= Mem[PC]`, `PC <= PC+4` | `DECODE` |
| `DECODE` | `A <= RF[rs]`, `B <= RF[rt]` | `EXEC`, `JUMP`, hoặc `FETCH` |
| `EXEC` | `ALUOut <= ALU(...)` | `WB`, `MEMREAD`, `MEMWRITE`, `BRANCH` |
| `MEMREAD` | `MDR <= Mem[ALUOut]` | `WB` |
| `MEMWRITE` | `Mem[ALUOut] <= B` | `FETCH` |
| `WB` | `RF[dest] <= ALUOut` hoặc `MDR` | `FETCH` |
| `BRANCH` | nếu điều kiện đúng: `PC <= PC + sign_ext(imm)<<2` | `FETCH` |
| `JUMP` | nhảy tới đích J-type hoặc `A`; `jal` ghi `$31` | `FETCH` |

- Branch target tính từ PC đã tăng 4.
- `jal` ghi `PC+4` vào `$31`.
- `jr` dùng giá trị đã chốt trong `A`.
- Reset đồng bộ (active-high) xóa PC, thanh ghi tạm và register file.
- Địa chỉ bộ nhớ dùng `PC` khi fetch instruction, `ALUOut` khi load/store.
- Các khối RTL:
  - `src/alu.v`: AND, OR, ADD, SUB, signed SLT, SLL, SRL, SRA, LUI, XOR, NOR.
  - `src/regfile.v`: register file 32x32, 2 cổng đọc, 1 cổng ghi.
  - `src/memory.v`: bộ nhớ hợp nhất 1024 word.
  - `src/control_fsm.v`: FSM điều khiển và decode.
  - `src/mips_cpu.v`: datapath và top-level.

Sơ đồ datapath/FSM chi tiết nằm trong `docs/report.md`.

## Overall folder structure

```text
multicycle-mips-cpu/
├── README.md
├── .gitignore
├── run_tests.ps1          # build + chạy toàn bộ regression
├── src/                   # RTL
│   ├── alu.v
│   ├── control_fsm.v
│   ├── memory.v
│   ├── mips_cpu.v
│   └── regfile.v
├── testbench/             # unit test + CPU testbench
│   ├── tb_alu.v
│   ├── tb_memory.v
│   ├── tb_mips.v
│   └── tb_regfile.v
├── mips/                  # chương trình hex cho CPU
│   ├── arith.hex
│   ├── branch.hex
│   ├── branch_big.hex
│   ├── corner.hex
│   ├── invalid.hex
│   ├── jrreg.hex
│   ├── jump.hex
│   ├── loop.hex
│   ├── mem.hex
│   ├── nested.hex
│   ├── shift.hex
│   └── zero.hex
└── docs/
    └── report.md
```

## Tools và Req

- Icarus Verilog (`iverilog`, `vvp`) — compile và simulate.
- GTKWave — xem waveform (tùy chọn).
- PowerShell — chạy `run_tests.ps1` (Windows có sẵn).
- Không dùng dependency ngoài; RTL viết theo Verilog-2005.

## Cách simulate

Chạy toàn bộ regression:

```powershell
.\run_tests.ps1
```

Script build từng testbench, chạy 3 unit test và 13 chương trình MIPS, dừng
ngay khi build/test fail.

Chạy tay một chương trình:

```powershell
iverilog -g2005 -o build/tb_mips.out src/*.v testbench/tb_mips.v
vvp build/tb_mips.out +PROG=mips/loop.hex +TEST=loop
```

Thêm `+VCD=build/loop.vcd` để xuất waveform:

```powershell
vvp build/tb_mips.out +PROG=mips/jump.hex +TEST=jump +VCD=build/jump.vcd
gtkwave build/jump.vcd
```

Một số signal hữu ích khi debug: `pc_out`, `state_out`, `dut.ir`, `dut.a`,
`dut.b`, `dut.aluout`, `dut.u_rf.regs[31]`, `dut.u_mem.mem[256]`.

## Expected output

Khi mọi thứ pass, output kết thúc bằng:

```text
ALL TESTS PASS
```

Mỗi test in ra `PASS <tên test>`; testbench CPU chạy 500 chu kỳ, load chương
trình bằng `$readmemh`, rồi so sánh register file và data memory với giá trị
mong đợi (lệch sẽ gọi `$fatal`).

| Test | Coverage |
|---|---|
| `tb_alu` | toàn bộ phép ALU, signed `slt`, shift, `lui`, zero flag |
| `tb_regfile` | reset, đọc 2 cổng, bảo vệ `$0` |
| `tb_memory` | ghi/đọc word, write enable |
| `arith` | R-type arithmetic/logic, `slt`, shift, `sw` |
| `mem` | `lw`, `sw`, base+offset, giá trị âm |
| `branch` | `beq`/`bne` taken và not taken |
| `jump` | `j`, `jal`, `jr`, link register |
| `shift` | `sll`, `srl`, `sra`, `xor`, `nor`, `lui`, `andi`, `ori` |
| `loop` | branch lùi, loop, `add`, `sw`, `lw` |
| `invalid` | opcode lạ và `nop` |
| `corner` | overflow/wrap, signed `slt` biên, shift 31, `$0`, offset âm |
| `jrreg` | `jr` qua thanh ghi tính toán, không chỉ `$ra` |
| `nested` | `jal`/`jr` lồng nhau với `$ra` lưu thủ công |
| `zero` | ghi vào `$0` qua nhiều loại lệnh |
| `branch_big` | branch offset dương/âm lớn |
| `reset` | reset sau khi chương trình đã thay đổi state |

## Checklist

- [x] ALU, register file, memory và unit test
- [x] Datapath multicycle (`IR`, `A`, `B`, `ALUOut`, `MDR`, PC)
- [x] Control FSM 8 trạng thái
- [x] ISA R-type, I-type, J-type (21 lệnh)
- [x] CPU testbench và 13 chương trình hex
- [x] Regression script `run_tests.ps1` — `ALL TESTS PASS`
- [x] Báo cáo thiết kế `docs/report.md`
- [ ] Tổng hợp FPGA / constraints (không nằm trong phạm vi môn học)

## Các lỗi và limitations

- Chỉ mô phỏng; chưa có constraints hay flow tổng hợp FPGA.
- Bộ nhớ hợp nhất 4 KB; địa chỉ wrap modulo 4 KB.
- `lw`/`sw` phải word-aligned; bit thấp bị bỏ qua (không báo lỗi).
- Opcode không hợp lệ được xử lý như NOP.
- Không có branch delay slot, exception, cache, pipeline hay hazard logic.
- Testbench chạy ngân sách cố định 500 chu kỳ, không phải cơ chế dừng tổng quát.
- Chưa có hỗ trợ byte/halfword load/store, multiply/divide, syscall.