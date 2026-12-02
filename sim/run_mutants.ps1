# ---------------------------------------------------------------------------
# Mutation regression: re-runs the whole verification environment against DUT
# variants with one injected fault each (macros BUG_* in rtl/*.sv).
# The environment is considered effective when EVERY mutant is reported FAIL.
#
#   cd ARM_Verification\sim
#   powershell -ExecutionPolicy Bypass -File run_mutants.ps1
#
# Needs vsim.exe in PATH (or set $env:MODELSIM_BIN).
# ---------------------------------------------------------------------------
$ErrorActionPreference = "Stop"
if ($env:MODELSIM_BIN) { $env:PATH = "$env:MODELSIM_BIN;$env:PATH" }
Set-Location $PSScriptRoot

$mutants = @(
  @{ Name = "BUG_SUB_AS_ADD";        Desc = "ALU: SUB executes as ADD" },
  @{ Name = "BUG_AND_AS_OR";         Desc = "ALU: AND executes as OR" },
  @{ Name = "BUG_BEQ_INVERT";        Desc = "condcheck: EQ condition inverted" },
  @{ Name = "BUG_BRANCH_NO_SHIFT";   Desc = "extend: branch offset not shifted left by 2" },
  @{ Name = "BUG_FLAGS_IGNORE_S";    Desc = "decoder: flags updated even when S=0" },
  @{ Name = "BUG_LDR_NO_MEMTOREG";   Desc = "datapath: LDR writes address instead of data" },
  @{ Name = "BUG_DMEM_ALIAS";        Desc = "dmem: address aliasing (only 5 index bits)" }
)

$summary = @()
foreach ($m in $mutants) {
  $n = $m.Name
  $env:ARM_DEFS     = "+define+$n"
  $env:ARM_PLUSARGS = "+QUIET +PREFIX=../results/mutants/${n}_"
  $env:ARM_LOG      = "../results/mutants/$n.log"
  $env:ARM_WLF      = "../results/mutants/$n.wlf"
  Write-Host "=== running mutant $n : $($m.Desc)"
  & vsim -c -do run.do | Out-Null
  $log = Get-Content "../results/mutants/$n.log"
  $res = ($log | Select-String "VERIFICATION RESULT").Line
  $fails = ($log | Select-String "\*\*FAIL\*\*").Count
  $line = ($log | Select-String "Tests run=").Line
  $detected = $res -match "FAIL"
  $summary += [pscustomobject]@{ Mutant = $n; Detected = $(if ($detected) {"YES"} else {"NO  <-- escaped"});
                                 FailLines = $fails; Fault = $m.Desc }
  Write-Host "    $res  | $line"
}

Remove-Item Env:ARM_DEFS, Env:ARM_PLUSARGS, Env:ARM_LOG, Env:ARM_WLF
$summary | Format-Table -AutoSize
$summary | Format-Table -AutoSize | Out-String | Set-Content "../results/mutation_summary.txt"
$escaped = ($summary | Where-Object { $_.Detected -ne "YES" }).Count
if ($escaped -eq 0) { Write-Host "ALL MUTANTS DETECTED" } else { Write-Host "$escaped mutant(s) escaped"; exit 1 }
