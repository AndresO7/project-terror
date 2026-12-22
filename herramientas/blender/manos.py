"""Manos en primera persona. Origen en la muñeca, dedos hacia +y (adelante en Godot),
palma hacia -z. Uso: manos.py apoyada_i | apoyada_d | palma | navaja | reloj"""
import sys, os
sys.path.insert(0, os.path.dirname(__file__))
from taller import *
from persona import *

PIEL_J = "#b98663"
ABIERTA = dict(indice=(14, 20, 12, 9), medio=(12, 22, 12, 1), anular=(15, 24, 12, -7), menique=(18, 24, 12, -17), pulgar=(52, 14, 12))
PALMA = dict(indice=(4, 16, 12, 5), medio=(7, 18, 12, 0), anular=(12, 22, 14, -5), menique=(18, 26, 16, -13), pulgar=(34, 12, 14))
PUNO = dict(indice=(62, 74, 40, 2), medio=(66, 78, 42, 0), anular=(68, 80, 42, -2), menique=(70, 78, 42, -4), pulgar=(16, 42, 38))
FLOJA = dict(indice=(20, 30, 16, 3), medio=(26, 36, 18, 0), anular=(32, 38, 18, -3), menique=(36, 38, 18, -7), pulgar=(30, 24, 18))
POSES = dict(apoyada_i=("i", ABIERTA, (0, 1, -0.02)), apoyada_d=("d", ABIERTA, (0, 1, -0.02)),
             palma=("d", PALMA, (0, 1, 0.0)), navaja=("d", PUNO, (0, 1, 0)), reloj=("i", FLOJA, (0, 1, -0.10)))


def hacer(nombre):
    lado, dedos, D = POSES[nombre]
    N = v(0, 0, -1)
    s = 1.06
    piel = srgb(PIEL_J)
    c = Campo(0.0021, 0.01)
    mano(c, (0, 0, 0), D, N, lado, dedos, s=s, color=piel, grueso=1.05, unas=True)
    c.capsula(v(0, -0.02, 0), v(0, -0.20, 0.004), 0.0265 * s, 0.036 * s, piel, k=0.02, aplasta=(N, 0.76))
    # tendones y nudillos
    T = np.cross(N, unit(D)) if lado == "i" else np.cross(unit(D), N)
    for lat, av, _, _ in DEDOS.values():
        c.capsula(v(0, 0.02, 0.0105) * s + T * lat * 0.45 * s, v(0, av - 0.004, 0.0118) * s + T * lat * s, 0.0032, 0.0042, piel, k=0.009)
    c.deformar(lambda p: 0.0006 * ruido3(p, 0.012, 3) + 0.0004 * ruido3(p, 0.005, 8))

    def pinta(p, n, col):
        # nudillos y yemas más rojos, tierra en las uñas y los pliegues
        r = np.zeros(len(p))
        for lat, av, L, _ in DEDOS.values():
            q = v(0, av, 0) * s + T * lat * s
            r = np.maximum(r, np.exp(-((p - q) ** 2).sum(1) / 0.011 ** 2))
        m = ruido3(p, 0.03, 5, 3)
        col = col * (1 + 0.07 * m)[:, None]
        col = col * (1 - 0.30 * r[:, None]) + srgb("#a8553a") * 0.30 * r[:, None]
        sucio = np.clip(ruido3(p, 0.018, 9, 2) - 0.35, 0, 1) * (p[:, 1] > 0.02)
        return col * (1 - 0.6 * sucio[:, None]) + srgb("#4a3626") * 0.6 * sucio[:, None]
    desde_campo("mano", c, material("piel", PIEL_J, 0.75, vertice=True), 11000, pinta, oclusion=0.75)
    # manga de franela
    y0 = -0.075 if nombre != "reloj" else -0.118
    c = Campo(0.0042, 0.012)
    largo = -0.86 if nombre.startswith("apoyada") else -0.46      # al estirarse no se tiene que ver dónde acaba el brazo
    c.capsula(v(0, y0 - 0.02, 0), v(0, largo, -0.03), 0.0475, 0.070 if largo > -0.5 else 0.084, srgb("#ffffff"), aplasta=(N, 0.88))
    c.toro(v(0, y0 - 0.014, 0), v(0, 1, 0), 0.0415, 0.0095, srgb("#d8d8d8"), k=0.008)
    c.semiespacio(v(0, y0, 0), v(0, 1, 0), k=0.004)
    c.capsula(v(0, y0 - 0.010, 0), v(0, y0 + 0.05, 0), 0.0345, 0.0360, None, k=0.004, modo="resta", aplasta=(N, 0.86))
    c.deformar(lambda p: 0.0018 * ruido3(p, 0.055, 4) + 0.0018 * np.sin(p[:, 1] * 125 + 3 * ruido3(p, 0.07, 2)) * np.exp(-((p[:, 1] - y0 + 0.07) / 0.09) ** 2))
    desde_campo("manga", c, material("franela", "#4f5a3a", 0.95, vertice=True), 4200, oclusion=0.7)
    if nombre in ("palma", "navaja"):
        M = np.eye(4)
        if nombre == "palma":        # el hongo acostado en la palma, el sombrero sobre los dedos
            M[:3, 2] = unit(v(0, np.cos(0.24), -np.sin(0.24)))
            M[:3, 0] = T
            M[:3, 1] = np.cross(M[:3, 2], M[:3, 0])
            M[:3, 3] = v(0, 0.026, -0.030) * s
        else:                         # la hoja sale por el lado del pulgar
            M[:3, 1] = T
            M[:3, 2] = v(0, 1, 0)
            M[:3, 0] = np.cross(M[:3, 1], M[:3, 2])
            M[:3, 3] = v(0, 0.082, -0.026) * s + T * 0.038
        vacio("agarre", M)
    if nombre == "reloj":
        reloj(v(0, -0.052, 0.0))
    exportar("mano_" + nombre)
    vista_previa("mano_" + nombre, ((180, 60), (120, 20), (0, -50)), tam=420, radio=0.17, foco=(0, 0.02, 0), muestras=12)


def reloj(o):
    p = Pieza()
    h = 0.0245          # alto del dorso de la muñeca
    p.caja(o + v(0, 0, h + 0.0035), (0.0185, 0.0225, 0.0052), "#26272a", bisel=0.0035)
    p.caja(o + v(0, 0, h + 0.0088), (0.0165, 0.0205, 0.0010), "#3a3c40", bisel=0.0009)
    p.caja(o + v(-0.0133, 0, h + 0.0099), (0.0014, 0.0120, 0.0002), "#8a7a4a")
    for sx in (-1, 1):
        for y in (-0.010, 0.010):
            p.cilindro(o + v(sx * 0.018, y, h + 0.0035), o + v(sx * 0.0212, y, h + 0.0035), 0.0019, "#8d8f90", lados=8)
    # correa: banda elíptica alrededor de la muñeca
    n = 40
    vs, fs = [], []
    for i in range(n + 1):
        t = np.pi * 0.5 + 0.50 + (2 * np.pi - 1.0) * i / n
        for y, g in ((-0.0085, 0), (0.0085, 0), (0.0085, 0.0022), (-0.0085, 0.0022)):
            vs.append(o + v(np.cos(t) * (0.0315 + g), y, np.sin(t) * (0.0255 + g) - 0.0005))
    for i in range(n):
        for k in range(4):
            k2 = (k + 1) % 4
            fs.append((i * 4 + k, i * 4 + k2, (i + 1) * 4 + k2, (i + 1) * 4 + k))
    p._suma(vs, fs, "#1d1e20")
    p.objeto("reloj", "plastico_reloj", 0.4, suave=True)
    q = Pieza()
    q.caja(o + v(0.0015, 0, h + 0.0100), (0.0104, 0.0168, 0.0002), "#8f9a7c")
    q.objeto("pantalla", "lcd", 0.3)
    M = np.eye(4)            # x hacia los dedos: la hora se lee con el brazo cruzado frente a la cara
    M[:3, 0], M[:3, 1], M[:3, 2] = v(0, 1, 0), v(-1, 0, 0), v(0, 0, 1)
    M[:3, 3] = o + v(0.0015, 0, h + 0.0106)
    vacio("cara_reloj", M)


if __name__ == "__main__":
    limpiar()
    hacer(sys.argv[1])
