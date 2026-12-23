#!/usr/bin/env bash
# El autopiloto juega y guarda lo que vería quien juega. Uso: herramientas/fotos.sh carpeta escena cada_cuantos_segundos [desde_el_segundo]
cd "$(dirname "$0")/.." || exit 1
mkdir -p "$1"
timeout -k 3 "${LIMITE:-100}" xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --windowed --audio-driver Dummy --fixed-fps 30 \
  -- --autopiloto --escena="$2" --hasta="$2" --rapidez=1 --fotos="$1" --cada="$3" --desde="${4:-0}" 2>&1 | grep -E "AUTOPILOTO (RES|err|trab)"
