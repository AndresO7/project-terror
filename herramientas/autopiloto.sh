#!/usr/bin/env bash
# Prueba las escenas por separado y a la vez. Uso: herramientas/autopiloto.sh [escenas...]   (sin números: las trece)
# El juego de corrido se prueba con: godot --headless --path . -- --autopiloto
cd "$(dirname "$0")/.." || exit 1
[ $# -gt 0 ] || set -- 9 11 13 8 5 10 3 2 1 4 6 7 12
export LIMITE="${LIMITE:-100}" RAPIDEZ="${RAPIDEZ:-12}"
printf '%s\n' "$@" | xargs -P "${PARALELO:-4}" -I{} sh -c '
  timeout -k 3 "$LIMITE" godot --headless --path . --fixed-fps 60 -- --autopiloto --escena={} --hasta={} --rapidez="$RAPIDEZ" 2>&1 \
    | grep -E "AUTOPILOTO|SCRIPT ERROR|   at: .*res://" | sed "s/^/[{}] /" | sort -u | head -30'
