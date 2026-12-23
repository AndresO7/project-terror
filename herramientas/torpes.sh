#!/usr/bin/env bash
# Juegan varias personas torpes: se distraen, caminan a cualquier lado y aprietan de todo. Tienen que poder terminar.
# Uso: herramientas/torpes.sh [desde] [hasta] [escena] [hasta_escena]     (cada número es una persona distinta y siempre hace lo mismo)
cd "$(dirname "$0")/.." || exit 1
uno() {
  timeout -k 3 "${LIMITE:-110}" godot --headless --path . --fixed-fps 60 -- --autopiloto --rapidez=1 --torpe="$1" --escena="$E1" --hasta="$E2" 2>&1 \
    | grep -E "RESULTADO|total|regla rota|SCRIPT|AUTOPILOTO error|trabado|   at: .*res:" | sort -u | head -8 | sed "s/^/[$1] /"
}
export -f uno
export E1="${3:-1}" E2="${4:-13}" LIMITE
seq "${1:-1}" "${2:-8}" | xargs -P "${PARALELO:-4}" -I{} bash -c 'uno {}'
