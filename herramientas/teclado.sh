#!/usr/bin/env bash
# Juega con teclado y ratón del sistema, no con el autopiloto: así se ven los errores de quien pausa, sale y vuelve.
# Uso: herramientas/teclado.sh carpeta pasos.sh [argumentos del juego]
# pasos.sh usa xdotool y la función foto:   xdotool key Return; sleep 12; foto menu
# Necesita xdotool e imagemagick. Guarda partida y opciones en carpeta/datos, no en las de verdad.
cd "$(dirname "$0")/.." || exit 1
salida="$(realpath -m "$1")"; pasos="$(realpath "$2")"; shift 2
mkdir -p "$salida/datos"
export XDG_DATA_HOME="$salida/datos" DISPLAY=":${PANTALLA:-77}"
Xvfb "$DISPLAY" -screen 0 "${RES:-640x360}x24" > /dev/null 2>&1 & x=$!
sleep 1
godot --path . --windowed --resolution "${RES:-640x360}" --position 0,0 --audio-driver Dummy -- "$@" > "$salida/registro.txt" 2>&1 & g=$!
sleep "${ESPERA:-16}"
foto() { import -window root "$salida/$1.png"; }
# shellcheck disable=SC1090
. "$pasos"
kill "$g"; sleep 0.5; kill "$x"
grep -E "SCRIPT|ERROR|at: .*res://" "$salida/registro.txt" | head -20
