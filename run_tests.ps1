$ErrorActionPreference = "Stop"

$root = Split-Path -Parent $MyInvocation.MyCommand.Path
Push-Location $root
try {
    New-Item -ItemType Directory -Force build | Out-Null
    $iverilog = "iverilog"
    $vvp = "vvp"
    $failed = 0

    function Build-Test {
        param([string]$out, [string[]]$files)
        & $iverilog -g2005 -o $out @files
        if ($LASTEXITCODE -ne 0) {
            throw "Compile failed: $out"
        }
    }

    function Run-Test {
        param([string]$exe, [string[]]$plusargs = @())
        $text = (& $vvp $exe @plusargs 2>&1 | Out-String)
        Write-Host $text.TrimEnd()
        return ($LASTEXITCODE -eq 0 -and $text -match "PASS")
    }

    $unitTests = @(
        @{ Name = "tb_alu";     Out = "build/tb_alu.out";     Files = @("src/alu.v", "testbench/tb_alu.v") },
        @{ Name = "tb_regfile"; Out = "build/tb_regfile.out"; Files = @("src/regfile.v", "testbench/tb_regfile.v") },
        @{ Name = "tb_memory";  Out = "build/tb_memory.out";  Files = @("src/memory.v", "testbench/tb_memory.v") }
    )

    foreach ($test in $unitTests) {
        Write-Host "=== $($test.Name) ==="
        Build-Test $test.Out $test.Files
        if (-not (Run-Test $test.Out)) {
            $failed = $failed + 1
        }
    }

    Write-Host "=== tb_mips build ==="
    Build-Test "build/tb_mips.out" @(
        "src/alu.v", "src/regfile.v", "src/memory.v",
        "src/control_fsm.v", "src/mips_cpu.v", "testbench/tb_mips.v"
    )

    $cpuTests = @(
        @{ Name = "arith";  File = "mips/arith.hex" },
        @{ Name = "mem";    File = "mips/mem.hex" },
        @{ Name = "branch"; File = "mips/branch.hex" },
        @{ Name = "jump";   File = "mips/jump.hex" },
        @{ Name = "shift";  File = "mips/shift.hex" },
        @{ Name = "loop";   File = "mips/loop.hex" },
        @{ Name = "invalid"; File = "mips/invalid.hex" },
        @{ Name = "corner"; File = "mips/corner.hex" },
        @{ Name = "jrreg";  File = "mips/jrreg.hex" },
        @{ Name = "nested"; File = "mips/nested.hex" },
        @{ Name = "zero";   File = "mips/zero.hex" },
        @{ Name = "branch_big"; File = "mips/branch_big.hex" },
        @{ Name = "reset";  File = "mips/loop.hex"; Extra = @("+RESET_AT=50") }
    )

    foreach ($test in $cpuTests) {
        Write-Host "=== tb_mips $($test.Name) ==="
        $plusargs = @("+PROG=$($test.File)", "+TEST=$($test.Name)")
        if ($test.Extra) {
            $plusargs += $test.Extra
        }
        $ok = Run-Test "build/tb_mips.out" $plusargs
        if (-not $ok) {
            $failed = $failed + 1
        }
    }

    if ($failed -ne 0) {
        Write-Host "$failed test(s) FAILED" -ForegroundColor Red
        exit 1
    }
    Write-Host "ALL TESTS PASS" -ForegroundColor Green
}
finally {
    Pop-Location
}
