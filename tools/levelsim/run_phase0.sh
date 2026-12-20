#!/bin/sh
# ClassIntel leveling sim Phase 0 (D-014), for Linux or macOS. Same steps as run_phase0.ps1.
# usage: sh tools/levelsim/run_phase0.sh [levelstats.csv] [workers]
set -e
WS="${TMPDIR:-/tmp}/wowsims-forever"; LS=""; [ -n "$1" ] && LS="--levelstats $1"; WK="${2:-8}"
[ -d "$WS" ] || git clone https://github.com/wowsims/forever "$WS"
git -C "$WS" fetch origin 784897e1083b0a2cb0cc1bba9c969c92bdd29cf6 && git -C "$WS" checkout --quiet 784897e1083b0a2cb0cc1bba9c969c92bdd29cf6
OUT=ClassIntel_levelsim_results.txt; HERE=$(pwd)
{ echo "== cores: $(getconf _NPROCESSORS_ONLN)"
  echo "== 1. selftest"; python3 -I tools/levelsim/levelsim.py selftest
  echo "== 2. rotation prototype (iterations 50)"; time python3 -I tools/levelsim/levelsim.py rotation --wowsims "$WS" --iterations 50 $LS
  echo "== 3. beam search 10-30, beam 50, iterations 20, workers $WK"; time python3 -I tools/levelsim/levelsim.py beam --wowsims "$WS" --iterations 20 --workers "$WK" $LS
  echo "== 4. WoWSims at 60 (ns per iteration)"
  if command -v go >/dev/null; then (cd "$WS" && go test ./sim/paladin/retribution -run XXX -bench BenchmarkRetribution -benchtime 20x); else echo "go not installed: skipped"; fi
} > "$HERE/$OUT" 2>&1
echo "done: send $OUT"
