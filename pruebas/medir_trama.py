"""¿Vibra la trama de tinta al mover la cámara? Compara cuadros de un paneo lento ya alineados.
Primero: RES=960x540 EXTRA="--cuadros=3 --paneo=1.5" herramientas/capturar.sh carpeta 01
Después: /opt/blender-py/bin/python pruebas/medir_trama.py carpeta/plano-01"""
import sys
import numpy as np
from PIL import Image
from scipy.ndimage import shift

base = sys.argv[1]


def leer(modo, i):
    return np.asarray(Image.open(f"{base}-{modo}{i}.png").convert("L"), float) / 255


def corrimiento(a, b):
    F = np.fft.rfft2(a) * np.conj(np.fft.rfft2(b))
    c = np.fft.irfft2(F / (np.abs(F) + 1e-9), a.shape)
    y, x = np.unravel_index(c.argmax(), c.shape)
    return (y + a.shape[0] // 2) % a.shape[0] - a.shape[0] // 2, (x + a.shape[1] // 2) % a.shape[1] - a.shape[1] // 2


for modo in ("sin", "con"):
    c = [leer(modo, i) for i in range(5)]
    H, W = c[0].shape
    r = (slice(int(H * 0.30), int(H * 0.72)), slice(W // 2 - 130, W // 2 + 130))
    quieto = np.abs(np.diff(c[0], axis=1))[r].mean()          # cuánto detalle hay: la escala para comparar
    res = []
    for i in (2, 4):                                          # corrimientos enteros: alinear no agrega error
        dy, dx = corrimiento(c[i][r], c[0][r])
        res.append((dx, np.abs(shift(c[i], (-dy, -dx), order=0)[r] - c[0][r]).mean()))
    print(f"{modo} trama: detalle entre píxeles vecinos {quieto:.4f}; " + "; ".join(f"tras {abs(dx)} px, cambio {e:.4f} ({e / quieto:.0%} del detalle)" for dx, e in res))
