#!/usr/bin/env bash
# Captura planos en paralelo. Uso: herramientas/capturar.sh [carpeta] 01 02 ...   (sin números: los veinte)
# Por software (lavapipe); dos a la vez rinden más que uno en una máquina de 4 núcleos.
cd "$(dirname "$0")/.." || exit 1
salida="capturas"
if [ -d "${1:-}" ]; then salida="$1"; shift; fi
[ $# -gt 0 ] || set -- 01 02 03 04 05 06 07 08 09 10 11 12 13 14 15 16 17 18 19 20
export LIMITE
printf '%s\n' "$@" | xargs -P "${PARALELO:-3}" -I{} sh -c '
  timeout -k 3 "${LIMITE:-75}" xvfb-run -a -s "-screen 0 1920x1080x24" godot --path . --windowed --audio-driver Dummy \
    -- --captura={} --res='"${RES:-1920x1080}"' "--salida='"$salida"'/plano-%02d.png" '"${EXTRA:-}"' 2>&1 | grep -E "CAPTURA|ERROR|Error|OpenGL|   at:|GDScript" | head -20'
