#!/usr/bin/env bash
# Instala Godot y Blender (bpy) en la máquina de Claude Code en la nube.
# Ubuntu 24.04, como root. Se puede correr varias veces.
set -uo pipefail

GODOT_VERSION="4.8-stable"
GODOT_SHA512="3b56f9fe8f0ea24c9af9ed820d6f7897664aef4aa0fba5fa8cfc2ed6022782bba1a7a1ca69b940e680b0e942b3e154c651db1609c9eb9c96f31f2fad8352193b"
BPY_VERSION="5.3.1"
PY_BLENDER="/opt/blender-py"
fallos=0

aviso() { printf '\n== %s\n' "$*"; }

# Sin lavapipe (Vulkan por software) Godot cae a OpenGL sin avisar y el juego se ve distinto.
tiene_vulkan() { ls /usr/share/vulkan/icd.d/lvp_icd*.json >/dev/null 2>&1 && ldconfig -p | grep libvulkan.so.1 >/dev/null; }   # sin -q: con pipefail fallaba a ratos

if ! command -v xvfb-run >/dev/null || ! command -v ffmpeg >/dev/null || ! command -v espeak-ng >/dev/null || ! tiene_vulkan; then
  aviso "Paquetes del sistema"
  export DEBIAN_FRONTEND=noninteractive
  apt-get update -qq
  apt-get install -y -qq --no-install-recommends \
    xvfb xauth unzip curl ffmpeg espeak-ng fontconfig \
    libgl1 libegl1 libgl1-mesa-dri mesa-vulkan-drivers libvulkan1 vulkan-tools \
    libx11-6 libxi6 libxrender1 libxfixes3 libxxf86vm1 libxkbcommon0 \
    libsm6 libice6 libxcursor1 libxinerama1 libxrandr2 libxext6 \
    libasound2t64 libpulse0 || { aviso "FALLÓ: paquetes del sistema"; fallos=1; }
fi

if ! command -v godot >/dev/null; then
  aviso "Godot $GODOT_VERSION"
  archivo="Godot_v${GODOT_VERSION}_linux.x86_64"
  tmp="$(mktemp -d)"
  for url in \
    "https://github.com/godotengine/godot/releases/download/${GODOT_VERSION}/${archivo}.zip" \
    "https://downloads.sourceforge.net/project/godot-engine.mirror/${GODOT_VERSION}/${archivo}.zip"; do
    if curl -fsSL --retry 2 -m 240 -o "$tmp/godot.zip" "$url" \
      && echo "${GODOT_SHA512}  $tmp/godot.zip" | sha512sum --check --status; then
      unzip -q -o "$tmp/godot.zip" -d "$tmp"
      install -m 755 "$tmp/$archivo" /usr/local/bin/godot
      break
    fi
    aviso "No sirvió: $url"
  done
  rm -rf "$tmp"
fi

if ! "$PY_BLENDER/bin/python" -c "import bpy, skimage, scipy, PIL" >/dev/null 2>&1; then
  aviso "Blender (bpy $BPY_VERSION, pide Python 3.13)"
  command -v uv >/dev/null || pip install -q uv
  uv venv --python 3.13 --clear "$PY_BLENDER" \
    && uv pip install --python "$PY_BLENDER/bin/python" "bpy==$BPY_VERSION" numpy scipy pillow scikit-image \
    || { aviso "FALLÓ: bpy. Alternativa: apt-get install -y blender (versión más vieja)"; fallos=1; }
fi

aviso "Resultado"
if command -v godot >/dev/null; then echo "godot   $(godot --headless --version)"; else echo "godot   NO ESTÁ"; fallos=1; fi
if tiene_vulkan; then echo "vulkan  lavapipe"; else echo "vulkan  NO ESTÁ (las capturas no serían fieles)"; fallos=1; fi
"$PY_BLENDER/bin/python" -c "import bpy; print('blender', bpy.app.version_string)" 2>/dev/null \
  || { echo "blender NO ESTÁ"; fallos=1; }
exit "$fallos"
