# ClassIntel leveling sim (D-014, D-016): run on your PC, then send ClassIntel_levelsim_results.txt.
# Needs Python 3.9+ (python.org) and Git. Windows PowerShell 5.1 is enough. Start it from the ClassIntel folder:
#   powershell -ExecutionPolicy Bypass -File tools\levelsim\run_phase0.ps1
# Options: -Workers N (default: cores - 2), -Out C:\folder (results and checkpoints), -Resume, -Full (levels 10-60)
# Pause: create a file named PAUSE in the results folder; delete it to go on. Stop any time; -Resume goes on.
param([int]$Workers = 0, [string]$Out = "", [switch]$Resume, [switch]$Full)
# Native programs write notes to stderr; in Windows PowerShell 5.1 "Stop" plus 2>&1 turns any such line into a
# terminating error (bug 1 in 0.3.2's script), so errors are read from $LASTEXITCODE instead.
$ErrorActionPreference = "Continue"
$here = Get-Location
if (-not $Out) { $Out = Join-Path $here "ClassIntel_levelsim" }
if (-not (Test-Path $Out)) { New-Item -ItemType Directory -Path $Out | Out-Null }
if ($Workers -le 0) { $Workers = [Math]::Max(1, [Environment]::ProcessorCount - 2) }
$results = Join-Path $here "ClassIntel_levelsim_results.txt"
$ws = Join-Path $env:TEMP "wowsims-forever"
$failed = 0

# One step: run it, collect all its output, time it with a Stopwatch, then write the results file ONCE.
# (bug 2 in 0.3.2's script: Measure-Command { ... | Out-File -Append } | Out-File -Append opened the file twice.)
function Step([string]$title, [scriptblock]$body) {
  Write-Host "== $title"
  $sw = [Diagnostics.Stopwatch]::StartNew()
  $global:LASTEXITCODE = 0
  $lines = & $body 2>&1 | ForEach-Object { "$_" }
  $code = $LASTEXITCODE
  $sw.Stop()
  $lines | ForEach-Object { Write-Host $_ }
  $text = @("== $title") + $lines + @(("-- exit code {0}, {1:N1} s" -f $code, $sw.Elapsed.TotalSeconds))
  Add-Content -Path $results -Value $text -Encoding UTF8
  if ($code -ne 0) { $script:failed = $script:failed + 1 }
}

Set-Content -Path $results -Value @("ClassIntel leveling sim results", "== cores: $([Environment]::ProcessorCount), workers: $Workers") -Encoding UTF8
Step "0. WoWSims Forever at 784897e" {
  if (-not (Test-Path $ws)) { git clone --quiet https://github.com/wowsims/forever $ws }
  git -C $ws fetch --quiet origin 784897e1083b0a2cb0cc1bba9c969c92bdd29cf6
  git -C $ws checkout --quiet 784897e1083b0a2cb0cc1bba9c969c92bdd29cf6
  git -C $ws rev-parse HEAD
}
$csv = Join-Path $Out "levelstats.csv"
Step "1. levelstats CSV (CMaNGOS 1.12 tables + Forever racials, made on this PC)" {
  if (-not (Test-Path $csv)) { python -I tools\levelsim\make_levelstats.py --out $csv } else { "kept: $csv" }
}
Step "2. selftest" { python -I tools\levelsim\levelsim.py selftest }
Step "3. rotation table" { python -I tools\levelsim\levelsim.py rotation --wowsims $ws --levelstats $csv --iterations 50 }
Step "4. level 60 check against WoWSims's own result" { python -I tools\levelsim\levelsim.py check60 --wowsims $ws --levelstats $csv --iterations 20 }
$to = 30; if ($Full) { $to = 60 }
$extra = @(); if ($Resume) { $extra = @("--resume") }
Step "5. beam search levels 10-$to, beam 50, iterations 20" {
  python -I tools\levelsim\levelsim.py beam --wowsims $ws --levelstats $csv --iterations 20 --from 10 --to $to --workers $Workers --out $Out @extra
}
Step "6. full-run estimate (levels 10-60, from this PC's ms per sim)" {
  python -I tools\levelsim\levelsim.py estimate --wowsims $ws --levelstats $csv --from 10 --to 60 --workers $Workers --out $Out
}
Write-Host ""
Write-Host "done ($failed step(s) failed): send $results"
Read-Host "Press Enter to close this window"
