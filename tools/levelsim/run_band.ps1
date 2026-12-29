# ClassIntel leveling model by level band (D-025): run on your PC, then send ClassIntel_band_results.txt.
# Needs Python 3.9+ (python.org) and Git. Windows PowerShell 5.1 is enough. Start it from the ClassIntel folder:
#   powershell -ExecutionPolicy Bypass -File tools\levelsim\run_band.ps1 -All
# Options: -All (every built band in order: 1 = levels 1-9, 2 = levels 10-19 with the talent search, the D-029
#          imbue sweep and the guide thresholds), -Band N (one band), -Workers N (default: cores - 2), -Out C:\folder,
#          -Resume, -E19 path\to\ClassIntelCheck.lua (fit each band to your leveling data first)
# Pause: create a file named PAUSE in the results folder; delete it to go on. Stop any time; -Resume goes on.
param([int]$Band = 1, [switch]$All, [int]$Workers = 0, [string]$Out = "", [switch]$Resume, [string]$E19 = "")
# Native programs write notes to stderr: errors are read from $LASTEXITCODE, never from "Stop" (D-016 bug 1).
$ErrorActionPreference = "Continue"
$here = Get-Location
if (-not $Out) { $Out = Join-Path $here "ClassIntel_levelsim" }
if (-not (Test-Path $Out)) { New-Item -ItemType Directory -Path $Out | Out-Null }
if ($Workers -le 0) { $Workers = [Math]::Max(1, [Environment]::ProcessorCount - 2) }
$results = Join-Path $here "ClassIntel_band_results.txt"
$ws = Join-Path $env:TEMP "wowsims-forever"
$failed = 0
$bands = @($Band)
if ($All) { $bands = @(1, 2) }

# One step: collect all its output, time it with a Stopwatch, then write the results file ONCE (D-016 bug 2).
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
  $script:lastCode = $code
  if ($code -ne 0) { $script:failed = $script:failed + 1 }
}

Set-Content -Path $results -Value @("ClassIntel band(s) $($bands -join ', ') results", "== cores: $([Environment]::ProcessorCount), workers: $Workers") -Encoding UTF8
Step "0. WoWSims Forever at fd91935" {
  if (-not (Test-Path $ws)) { git clone --quiet https://github.com/wowsims/forever $ws }
  git -C $ws fetch --quiet origin fd919354c16973308ebd32ae94fc11916dead020
  git -C $ws checkout --quiet fd919354c16973308ebd32ae94fc11916dead020
  git -C $ws rev-parse HEAD
}
$csv = Join-Path $Out "levelstats.csv"
Step "1. levelstats CSV (CMaNGOS 1.12 tables + Forever racials, made on this PC)" {
  if (-not (Test-Path $csv)) { python -I tools\levelsim\make_levelstats.py --out $csv } else { "kept: $csv" }
}
$calib = Join-Path $Out "calib.json"
$lua = Join-Path $Out "BandSim.lua"
Step "2. selftest" { python -I tools\levelsim\bandsim.py selftest }
$extra = @(); if ($Resume) { $extra = @("--resume") }
foreach ($b in $bands) {
  if ($E19) {
    Step "3.$b fit band $b to your leveling data (E-19)" {
      python -I tools\levelsim\bandsim.py fit --band $b --wowsims $ws --levelstats $csv --e19 $E19 --out $Out
    }
  }
  $cal = @(); if (Test-Path $calib) { $cal = @("--calib", $calib) }
  # D-035 (BiSIntel lesson 6): count the band, run about 5% of it and check it makes sense before the full run
  Step "3b.$b band $b pilot (about 5%, sense checks)" {
    python -I tools\levelsim\bandsim.py pilot --band $b --wowsims $ws --levelstats $csv @cal
  }
  if ($script:lastCode -ne 0) {
    Step "4.$b skipped" { "skipped: band $b, because its pilot failed (see its message above); nothing runs on a model that fails a sense check" }
    continue
  }
  Step "4.$b band $b run (every class and way, 5 gear levels, 1-4 enemies, 5 travel distances, each way to travel)" {
    python -I tools\levelsim\bandsim.py run --band $b --wowsims $ws --levelstats $csv --workers $Workers --out $Out @cal @extra
  }
  if ($script:lastCode -eq 0) {
    Step "5.$b band $b verdict" { python -I tools\levelsim\bandsim.py verdict --band $b --out $Out @cal }
    Step "6.$b band $b guide check and export (D-028)" {
      python -I tools\levelsim\bandsim.py export --band $b --out $Out --lua $lua --pin fd91935 @cal
    }
  } else {
    Step "5.$b skipped" { "skipped: steps 5 and 6, because step 4 did not run (see its message above)" }
  }
  if ($b -eq 2) {
    Step "7. band 2 talent search (one point a level, 10-19, inside each tree; the overnight part)" {
      python -I tools\levelsim\bandsim.py search --wowsims $ws --levelstats $csv --workers $Workers --out $Out @extra
    }
    if ($script:lastCode -eq 0) {
      Step "8. band 2 talent orders against the guides (D-026)" {
        python -I tools\levelsim\bandsim.py report --wowsims $ws --out $Out
      }
    } else {
      Step "8. skipped" { "skipped: step 8, because step 7 did not finish (see its message above)" }
    }
    Step "9. D-029 Shaman imbue sweep (weapon speed 1.5-3.8, levels 10-60)" {
      python -I tools\levelsim\bandsim.py sweep --wowsims $ws --workers $Workers --out $Out @extra
    }
    Step "10. D-029 guide thresholds" { python -I tools\levelsim\bandsim.py thresholds --wowsims $ws --out $Out }
  }
}
Write-Host ""
Write-Host "done ($failed step(s) failed): send $results"
Read-Host "Press Enter to close this window"
