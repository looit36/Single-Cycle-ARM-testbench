# Render waveforms from the ModelSim GUI (real Wave window) into results/waveforms_modelsim/*.png
# Usage: powershell -File capture_waves.ps1   (run from the sim folder; takes ~1 min per case)
param([string]$Only = "")
$sim   = Split-Path -Parent $MyInvocation.MyCommand.Path
$outd  = Join-Path $sim "..\results\waveforms_modelsim"
$vsim  = "C:\intelFPGA\20.1\modelsim_ase\win32aloem\vsim.exe"
New-Item -ItemType Directory -Force $outd | Out-Null
Set-Location $sim

Add-Type @"
using System; using System.Text; using System.Runtime.InteropServices; using System.Collections.Generic;
public class WC {
  public delegate bool EnumProc(IntPtr h, IntPtr l);
  [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc p, IntPtr l);
  [DllImport("user32.dll")] public static extern int GetWindowText(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
  [DllImport("user32.dll")] public static extern bool MoveWindow(IntPtr h, int x, int y, int w, int ht, bool rep);
  [DllImport("user32.dll")] public static extern bool PrintWindow(IntPtr h, IntPtr hdc, uint f);
  [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
  public struct RECT { public int L,T,R,B; }
  public static List<IntPtr> All() { var l=new List<IntPtr>(); EnumWindows((h,x)=>{ if(IsWindowVisible(h)) l.Add(h); return true;}, IntPtr.Zero); return l; }
}
"@
Add-Type -AssemblyName System.Drawing

function Get-WaveHandle {
  $vish = (Get-Process vish -ErrorAction SilentlyContinue | Select-Object -First 1).Id
  foreach ($h in [WC]::All()) {
    $p = 0; [void][WC]::GetWindowThreadProcessId($h, [ref]$p)
    if ($p -ne $vish) { continue }
    $sb = New-Object Text.StringBuilder 256; [void][WC]::GetWindowText($h, $sb, 256)
    if ($sb.ToString() -ne "Wave") { continue }
    return $h
  }
  return $null
}
function Save-Handle($h, $png) {
  foreach ($once in 1) {
    $r = New-Object WC+RECT; [void][WC]::GetWindowRect($h, [ref]$r)
    $w = $r.R - $r.L; $ht = $r.B - $r.T
    $bmp = New-Object Drawing.Bitmap $w, $ht
    $g = [Drawing.Graphics]::FromImage($bmp); $hdc = $g.GetHdc()
    [void][WC]::PrintWindow($h, $hdc, 2); $g.ReleaseHdc($hdc); $g.Dispose()
    $bmp.Save($png); return "${w}x${ht}"
  }
  return $null
}

# name, test, define (empty = good RTL)
$cases = @(
  @("PASS_ADD_SUB_SIGNED_BOUNDARY", "ADD_SUB_SIGNED_BOUNDARY", ""),
  @("PASS_LOGIC_PATTERNS",          "LOGIC_PATTERNS",          ""),
  @("PASS_MEM_LD_BASIC",            "MEM_LD_BASIC",            ""),
  @("PASS_MEM_ST_OVERWRITE_READBACK","MEM_ST_OVERWRITE_READBACK",""),
  @("PASS_BRANCH_BEQ_TAKEN",        "BRANCH_BEQ_TAKEN",        ""),
  @("PASS_BRANCH_BEQ_NOT_TAKEN",    "BRANCH_BEQ_NOT_TAKEN",    ""),
  @("PASS_BRANCH_LOOP_BACKWARD",    "BRANCH_LOOP_BACKWARD",    ""),
  @("PASS_INTEG_BOOK_TAKEN",        "INTEG_BOOK_TAKEN",        ""),
  @("PASS_RESET_MID_REINIT",        "RESET_MID_REINIT",        ""),
  @("PASS_ADD_SUB_ZERO",            "ADD_SUB_ZERO",            ""),
  @("FAIL_BUG_SUB_AS_ADD",          "ADD_SUB_ZERO",            "BUG_SUB_AS_ADD"),
  @("FAIL_BUG_AND_AS_OR",           "LOGIC_PATTERNS",          "BUG_AND_AS_OR"),
  @("FAIL_BUG_BEQ_INVERT",          "BRANCH_BEQ_TAKEN",        "BUG_BEQ_INVERT"),
  @("FAIL_BUG_BRANCH_NO_SHIFT",     "BRANCH_BEQ_TAKEN",        "BUG_BRANCH_NO_SHIFT"),
  @("FAIL_BUG_FLAGS_IGNORE_S",      "ADD_SUB_ZERO",            "BUG_FLAGS_IGNORE_S"),
  @("FAIL_BUG_LDR_NO_MEMTOREG",     "MEM_LD_BASIC",            "BUG_LDR_NO_MEMTOREG"),
  @("FAIL_BUG_DMEM_ALIAS",          "MEM_ADDR_SWEEP",          "BUG_DMEM_ALIAS")
)

foreach ($c in $cases) {
  $name = $c[0]; if ($Only -and $name -notlike "*$Only*") { continue }
  Get-Process vish, vsimk, vsim -ErrorAction SilentlyContinue | Stop-Process -Force
  Start-Sleep 1
  Remove-Item "$sim\vsim.wlf" -ErrorAction SilentlyContinue
  $prefix = "../results/waveforms_modelsim/$name"
  $env:ARM_TEST = $c[1]
  $env:ARM_OUT  = $prefix
  if ($c[2]) { $env:ARM_DEFS = "+define+" + $c[2] } else { Remove-Item Env:ARM_DEFS -ErrorAction SilentlyContinue }
  Remove-Item "$outd\$name.done","$outd\$name.done2","$outd\$name.go","$outd\$name.bye" -ErrorAction SilentlyContinue
  Start-Process $vsim -ArgumentList "-do", "wave_one.do" -WorkingDirectory $sim
  $t = 0
  while (-not (Test-Path "$outd\$name.done") -and $t -lt 90) { Start-Sleep 1; $t++ }
  Start-Sleep 2
  $h = Get-WaveHandle
  [void][WC]::MoveWindow($h, 0, 0, 1700, 880, $true)
  Start-Sleep 2
  New-Item "$outd\$name.go" -ItemType File | Out-Null
  $t2 = 0
  while (-not (Test-Path "$outd\$name.done2") -and $t2 -lt 30) { Start-Sleep 1; $t2++ }
  Start-Sleep 2
  $res = Save-Handle $h "$outd\$name.png"
  New-Item "$outd\$name.bye" -ItemType File | Out-Null
  "$name : $res (waited ${t}s)"
  Get-Process vish, vsimk, vsim -ErrorAction SilentlyContinue | Stop-Process -Force
}
