# ClassIntel leveling sim Phase 0 (D-014): run on your PC, then send ClassIntel_levelsim_results.txt.
# Needs: Python 3.9+ (python.org), Git, and for step 4 Go (go.dev). Run from the ClassIntel folder:
#   powershell -ExecutionPolicy Bypass -File tools\levelsim\run_phase0.ps1 [-LevelStats C:\path\levelstats.csv]
param([string]$LevelStats = "", [int]$Workers = 8)
$ErrorActionPreference = "Stop"
$ws = Join-Path $env:TEMP "wowsims-forever"
if (-not (Test-Path $ws)) { git clone https://github.com/wowsims/forever $ws }
git -C $ws fetch origin 784897e1083b0a2cb0cc1bba9c969c92bdd29cf6
git -C $ws checkout --quiet 784897e1083b0a2cb0cc1bba9c969c92bdd29cf6
$out = Join-Path (Get-Location) "ClassIntel_levelsim_results.txt"
$ls = @(); if ($LevelStats) { $ls = @("--levelstats", $LevelStats) }
"== cores: $env:NUMBER_OF_PROCESSORS" | Out-File $out
"== 1. selftest" | Out-File $out -Append
python -I tools\levelsim\levelsim.py selftest 2>&1 | Out-File $out -Append
"== 2. rotation prototype (iterations 50)" | Out-File $out -Append
Measure-Command { python -I tools\levelsim\levelsim.py rotation --wowsims $ws --iterations 50 @ls 2>&1 | Out-File $out -Append } | Select-Object TotalSeconds | Out-File $out -Append
"== 3. beam search levels 10-30, beam 50, iterations 20, workers $Workers" | Out-File $out -Append
Measure-Command { python -I tools\levelsim\levelsim.py beam --wowsims $ws --iterations 20 --workers $Workers @ls 2>&1 | Out-File $out -Append } | Select-Object TotalSeconds | Out-File $out -Append
"== 4. WoWSims at 60, for the fork estimate (ns per iteration)" | Out-File $out -Append
if (Get-Command go -ErrorAction SilentlyContinue) {
  Push-Location $ws; go test ./sim/paladin/retribution -run XXX -bench BenchmarkRetribution -benchtime 20x 2>&1 | Out-File $out -Append; Pop-Location
} else { "go not installed: step 4 skipped" | Out-File $out -Append }
"done: send $out"
