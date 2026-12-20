#!/bin/sh
# ClassIntel leveling model by level band (D-025), for Linux or macOS. Same steps as run_band.ps1.
# usage: sh tools/levelsim/run_band.sh [--band N] [--workers N] [--out DIR] [--resume] [--e19 FILE]
# Pause: create DIR/PAUSE; delete it to go on. Stop any time; --resume goes on from the last saved class level.
WK=$(( $(getconf _NPROCESSORS_ONLN) - 2 )); [ "$WK" -lt 1 ] && WK=1
OUTDIR="$(pwd)/ClassIntel_levelsim"; RESUME=""; BAND=1; E19=""
while [ $# -gt 0 ]; do case "$1" in
  --band) BAND="$2"; shift ;; --workers) WK="$2"; shift ;; --out) OUTDIR="$2"; shift ;; --resume) RESUME="--resume" ;;
  --e19) E19="$2"; shift ;;
esac; shift; done
WS="${TMPDIR:-/tmp}/wowsims-forever"; RES="$(pwd)/ClassIntel_band_results.txt"; CSV="$OUTDIR/levelstats.csv"
CAL="$OUTDIR/calib.json"; mkdir -p "$OUTDIR"; FAILED=0
step() {  # a title, then the command: its output is collected, timed and written once
  T="$1"; shift; echo "== $T"; S=$(date +%s)
  OUT=$("$@" 2>&1); CODE=$?; echo "$OUT"
  printf '== %s\n%s\n-- exit code %s, %s s\n' "$T" "$OUT" "$CODE" "$(( $(date +%s) - S ))" >> "$RES"
  LAST=$CODE; [ "$CODE" -ne 0 ] && FAILED=$((FAILED + 1))
}
wowsims() { [ -d "$WS" ] || git clone --quiet https://github.com/wowsims/forever "$WS"
  git -C "$WS" fetch --quiet origin 784897e1083b0a2cb0cc1bba9c969c92bdd29cf6 && git -C "$WS" checkout --quiet 784897e1083b0a2cb0cc1bba9c969c92bdd29cf6 && git -C "$WS" rev-parse HEAD; }
levelstats() { if [ -f "$CSV" ]; then echo "kept: $CSV"; else python3 -I tools/levelsim/make_levelstats.py --out "$CSV"; fi; }
cal() { [ -f "$CAL" ] && echo "--calib $CAL"; }
printf 'ClassIntel band %s results\n== cores: %s, workers: %s\n' "$BAND" "$(getconf _NPROCESSORS_ONLN)" "$WK" > "$RES"
step "0. WoWSims Forever at 784897e" wowsims
step "1. levelstats CSV (CMaNGOS 1.12 tables + Forever racials, made on this PC)" levelstats
step "2. selftest" python3 -I tools/levelsim/bandsim.py selftest
[ -n "$E19" ] && step "3. fit band $BAND to your leveling data (E-19)" python3 -I tools/levelsim/bandsim.py fit --band "$BAND" --wowsims "$WS" --levelstats "$CSV" --e19 "$E19" --out "$OUTDIR"
step "4. band $BAND run" python3 -I tools/levelsim/bandsim.py run --band "$BAND" --wowsims "$WS" --levelstats "$CSV" --workers "$WK" --out "$OUTDIR" $(cal) $RESUME
if [ "$LAST" -eq 0 ]; then
  step "5. band $BAND verdict" python3 -I tools/levelsim/bandsim.py verdict --band "$BAND" --out "$OUTDIR" $(cal)
  step "6. band $BAND guide check and export (D-028)" python3 -I tools/levelsim/bandsim.py export --band "$BAND" --out "$OUTDIR" --lua "$OUTDIR/BandSim.lua" --pin 784897e $(cal)
else
  step "5. skipped" echo "skipped: steps 5 and 6, because step 4 did not run (see its message above)"
fi
echo "done ($FAILED step(s) failed): send $RES"
