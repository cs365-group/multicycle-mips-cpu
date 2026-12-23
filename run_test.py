#!/usr/bin/env python3
"""run_tests.py — build + run the full regression.

Equivalent to run_tests.ps1 / run_tests.sh.
Requires: python3, iverilog, vvp on PATH.
"""

import shutil
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent
BUILD = ROOT / "build"

IVERILOG = shutil.which("iverilog")
VVP = shutil.which("vvp")

UNIT_TESTS = [
    ("tb_alu",     "build/tb_alu.out",     ["src/alu.v",     "testbench/tb_alu.v"]),
    ("tb_regfile", "build/tb_regfile.out", ["src/regfile.v", "testbench/tb_regfile.v"]),
    ("tb_memory",  "build/tb_memory.out",  ["src/memory.v",  "testbench/tb_memory.v"]),
]

CPU_SOURCES = [
    "src/alu.v", "src/regfile.v", "src/memory.v",
    "src/control_fsm.v", "src/mips_cpu.v", "testbench/tb_mips.v",
]

# name, hex file, extra plusargs
CPU_TESTS = [
    ("arith",      "mips/arith.hex",      []),
    ("mem",        "mips/mem.hex",        []),
    ("branch",     "mips/branch.hex",     []),
    ("jump",       "mips/jump.hex",       []),
    ("shift",      "mips/shift.hex",      []),
    ("loop",       "mips/loop.hex",       []),
    ("invalid",    "mips/invalid.hex",    []),
    ("corner",     "mips/corner.hex",     []),
    ("jrreg",      "mips/jrreg.hex",      []),
    ("nested",     "mips/nested.hex",     []),
    ("zero",       "mips/zero.hex",       []),
    ("branch_big", "mips/branch_big.hex", []),
    ("reset",      "mips/loop.hex",       ["+RESET_AT=50"]),
]


def build(out, files):
    """Compile files into out / path. Returns False on failure."""
    cmd = [IVERILOG, "-g2005", "-o", out, *files]
    result = subprocess.run(cmd, cwd=ROOT, text=True)
    if result.returncode != 0:
        print(f"Compile failed: {out}", file=sys.stderr)
    return result.returncode == 0


def run_test(exe, plusargs=()):
    """Run a compiled testbench. Returns True if it exits 0 and printed PASS."""
    cmd = [VVP, exe, *plusargs]
    result = subprocess.run(cmd, cwd=ROOT, capture_output=True, text=True)
    output = (result.stdout + result.stderr).rstrip()
    print(output)
    return result.returncode == 0 and "PASS" in output


def run_unit(name, out, files):
    print(f"=== {name} ===")
    if not build(out, files):
        return False
    return run_test(out)


def main():
    for tool, name in ((IVERILOG, "iverilog"), (VVP, "vvp")):
        if tool is None:
            print(f"{name} not found on PATH", file=sys.stderr)
            return 127

    BUILD.mkdir(exist_ok=True)
    failed = 0

    for name, out, files in UNIT_TESTS:
        if not run_unit(name, out, files):
            failed += 1

    print("=== tb_mips build ===")
    if not build("build/tb_mips.out", CPU_SOURCES):
        print("CPU testbench failed to compile", file=sys.stderr)
        return 1

    for name, hexfile, extra in CPU_TESTS:
        print(f"=== tb_mips {name} ===")
        plusargs = [f"+PROG={hexfile}", f"+TEST={name}", *extra]
        if not run_test("build/tb_mips.out", plusargs):
            failed += 1

    if failed:
        print(f"{failed} test(s) FAILED", file=sys.stderr)
        return 1

    print("ALL TESTS PASS")
    return 0


if __name__ == "__main__":
    sys.exit(main())
