#!/bin/sh
# ClassIntel leveling model by level band (D-025), for Linux or macOS. Same steps as run_band.ps1.
# usage: sh tools/levelsim/run_band.sh [--all | --band N] [--workers N] [--out DIR] [--resume] [--e19 FILE]
# --all runs every built band in order (1, then 2 with the talent search, the D-029 sweep and thresholds).
# Pause: create DIR/PAUSE; delete it to go on. Stop any time; --resume goes on from the last saved part.
WK=$(( $(getconf _NPROCESSORS_ONLN) - 2 )); [ "$WK" -lt 1 ] && WK=1
OUTDIR="$(pwd)/ClassIntel_levelsim"; RESUME=""; BANDS=1; E19=""
while [ $# -gt 0 ]; do case "$1" in
  --band) BANDS="$2"; shift ;; --all) BANDS="1 2" ;; --workers) WK="$2"; shift ;; --out) OUTDIR="$2"; shift ;;
  --resume) RESUME="--resume" ;; --e19) E19="$2"; shift ;;
esac; shift; done
WS="${TMPDIR:-/tmp}/wowsims-forever"; RES="$(pwd)/ClassIntel_band_results.txt"; CSV="$OUTDIR/levelstats.csv"
CAL="$OUTDIR/calib.json"; LUA="$OUTDIR/BandSim.lua"; mkdir -p "$OUTDIR"; FAILED=0
step() {  # a title, then the command: its output is collected, timed and written once
  T="$1"; shift; echo "== $T"; S=$(date +%s)
  OUT=$("$@" 2>&1); CODE=$?; echo "$OUT"
  printf '== %s\n%s\n-- exit code %s, %s s\n' "$T" "$OUT" "$CODE" "$(( $(date +%s) - S ))" >> "$RES"
  LAST=$CODE; [ "$CODE" -ne 0 ] && FAILED=$((FAILED + 1))
}
wowsims() { [ -d "$WS" ] || git clone --quiet https://github.com/wowsims/forever "$WS"
  git -C "$WS" fetch --quiet origin fd919354c16973308ebd32ae94fc11916dead020 && git -C "$WS" checkout --quiet fd919354c16973308ebd32ae94fc11916dead020 && git -C "$WS" rev-parse HEAD; }
levelstats() { if [ -f "$CSV" ]; then echo "kept: $CSV"; else python3 -I tools/levelsim/make_levelstats.py --out "$CSV"; fi; }
cal() { [ -f "$CAL" ] && echo "--calib $CAL"; }
PY="python3 -I tools/levelsim/bandsim.py"
printf 'ClassIntel band(s) %s results\n== cores: %s, workers: %s\n' "$BANDS" "$(getconf _NPROCESSORS_ONLN)" "$WK" > "$RES"
step "0. WoWSims Forever at fd91935" wowsims
step "1. levelstats CSV (CMaNGOS 1.12 tables + Forever racials, made on this PC)" levelstats
step "2. selftest" $PY selftest
for BAND in $BANDS; do
  [ -n "$E19" ] && step "3.$BAND fit band $BAND to your leveling data (E-19)" $PY fit --band "$BAND" --wowsims "$WS" --levelstats "$CSV" --e19 "$E19" --out "$OUTDIR"
  # D-035 (BiSIntel lesson 6): count the band, run about 5% of it and check it makes sense before the full run
  step "3b.$BAND band $BAND pilot (about 5%, sense checks)" $PY pilot --band "$BAND" --wowsims "$WS" --levelstats "$CSV" $(cal)
  if [ "$LAST" -ne 0 ]; then
    step "4.$BAND skipped" echo "skipped: band $BAND, because its pilot failed (see its message above)"
    continue
  fi
  step "4.$BAND band $BAND run" $PY run --band "$BAND" --wowsims "$WS" --levelstats "$CSV" --workers "$WK" --out "$OUTDIR" $(cal) $RESUME
  if [ "$LAST" -eq 0 ]; then
    step "5.$BAND band $BAND verdict" $PY verdict --band "$BAND" --out "$OUTDIR" $(cal)
    step "6.$BAND band $BAND guide check and export (D-028)" $PY export --band "$BAND" --out "$OUTDIR" --lua "$LUA" --pin fd91935 $(cal)
  else
    step "5.$BAND skipped" echo "skipped: steps 5 and 6, because step 4 did not run (see its message above)"
  fi
  if [ "$BAND" = 2 ]; then
    step "7. band 2 talent search (the overnight part)" $PY search --wowsims "$WS" --levelstats "$CSV" --workers "$WK" --out "$OUTDIR" $RESUME
    if [ "$LAST" -eq 0 ]; then
      step "8. band 2 talent orders against the guides (D-026)" $PY report --wowsims "$WS" --out "$OUTDIR"
    else
      step "8. skipped" echo "skipped: step 8, because step 7 did not finish (see its message above)"
    fi
    step "9. D-029 Shaman imbue sweep" $PY sweep --wowsims "$WS" --workers "$WK" --out "$OUTDIR" $RESUME
    step "10. D-029 guide thresholds" $PY thresholds --wowsims "$WS" --out "$OUTDIR"
  fi
done
echo "done ($FAILED step(s) failed): send $RES"
