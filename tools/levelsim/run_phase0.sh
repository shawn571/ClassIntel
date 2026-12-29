#!/bin/sh
# ClassIntel leveling sim (D-014, D-016), for Linux or macOS. Same steps as run_phase0.ps1.
# usage: sh tools/levelsim/run_phase0.sh [--workers N] [--out DIR] [--resume] [--full]
# Pause: create DIR/PAUSE; delete it to go on. Stop any time; --resume goes on from the last saved level.
WK=$(( $(getconf _NPROCESSORS_ONLN) - 2 )); [ "$WK" -lt 1 ] && WK=1
OUTDIR="$(pwd)/ClassIntel_levelsim"; RESUME=""; TO=30
while [ $# -gt 0 ]; do case "$1" in
  --workers) WK="$2"; shift ;; --out) OUTDIR="$2"; shift ;; --resume) RESUME="--resume" ;; --full) TO=60 ;;
esac; shift; done
WS="${TMPDIR:-/tmp}/wowsims-forever"; RES="$(pwd)/ClassIntel_levelsim_results.txt"; CSV="$OUTDIR/levelstats.csv"
mkdir -p "$OUTDIR"; FAILED=0
step() {  # a title, then the command: its output is collected, timed and written once
  T="$1"; shift; echo "== $T"; S=$(date +%s)
  OUT=$("$@" 2>&1); CODE=$?; echo "$OUT"
  printf '== %s\n%s\n-- exit code %s, %s s\n' "$T" "$OUT" "$CODE" "$(( $(date +%s) - S ))" >> "$RES"
  [ "$CODE" -ne 0 ] && FAILED=$((FAILED + 1))
}
wowsims() { [ -d "$WS" ] || git clone --quiet https://github.com/wowsims/forever "$WS"
  git -C "$WS" fetch --quiet origin fd919354c16973308ebd32ae94fc11916dead020 && git -C "$WS" checkout --quiet fd919354c16973308ebd32ae94fc11916dead020 && git -C "$WS" rev-parse HEAD; }
levelstats() { if [ -f "$CSV" ]; then echo "kept: $CSV"; else python3 -I tools/levelsim/make_levelstats.py --out "$CSV"; fi; }
printf 'ClassIntel leveling sim results\n== cores: %s, workers: %s\n' "$(getconf _NPROCESSORS_ONLN)" "$WK" > "$RES"
step "0. WoWSims Forever at fd91935" wowsims
step "1. levelstats CSV (CMaNGOS 1.12 tables + Forever racials, made on this PC)" levelstats
step "2. selftest" python3 -I tools/levelsim/levelsim.py selftest
step "3. rotation table" python3 -I tools/levelsim/levelsim.py rotation --wowsims "$WS" --levelstats "$CSV" --iterations 50
step "4. level 60 check against WoWSims's own result" python3 -I tools/levelsim/levelsim.py check60 --wowsims "$WS" --levelstats "$CSV" --iterations 20
step "5. beam search levels 10-$TO, beam 50, iterations 20" python3 -I tools/levelsim/levelsim.py beam --wowsims "$WS" --levelstats "$CSV" --iterations 20 --from 10 --to "$TO" --workers "$WK" --out "$OUTDIR" $RESUME
step "6. full-run estimate (levels 10-60)" python3 -I tools/levelsim/levelsim.py estimate --wowsims "$WS" --levelstats "$CSV" --from 10 --to 60 --workers "$WK" --out "$OUTDIR"
echo "done ($FAILED step(s) failed): send $RES"
