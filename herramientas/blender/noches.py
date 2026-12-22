"""Cosas de la segunda parte: teléfono público, reloj de pared, cajas de cosecha, riscos y lo que se ve desde la cresta.
Uso: noches.py [nombres] (sin nombre: todo)."""
import sys, os
sys.path.insert(0, os.path.dirname(__file__))
from carretera import *
from arboles import Mata


def telefono():
    """Teléfono de monedas en su poste, con el techito de chapa. Mira a -Y."""
    limpiar(); o = Obra()
    AZUL = "#3f5a72"
    o.caja((0, 0.06, 0.05), (0.26, 0.24, 0.05), "cemento")
    o.caja((0, 0.12, 0.72), (0.05, 0.05, 0.64), "chapa_pintada", "#7d7b70")
    # cajón abierto por delante
    o.caja((0, 0.17, 1.42), (0.30, 0.02, 0.40), "chapa_pintada", AZUL)
    for s in (-1, 1):
        o.cara([(s * 0.30, 0.17, 1.02), (s * 0.30, -0.20, 1.12), (s * 0.30, -0.24, 1.82), (s * 0.30, 0.17, 1.82)], "chapa_pintada", None, AZUL, [0.7, 0.8, 1, 1])
        o.cara([(s * 0.325, 0.17, 1.02), (s * 0.325, -0.20, 1.12), (s * 0.325, -0.24, 1.82), (s * 0.325, 0.17, 1.82)], "chapa_pintada", None, AZUL, [0.7, 0.8, 1, 1])
        o.caja((s * 0.3125, -0.225, 1.47), (0.0125, 0.012, 0.35), "chapa_pintada", CREMA, rot((1, 0, 0), 0.057))
    o.caja((0, -0.03, 1.86), (0.35, 0.23, 0.04), "chapa_pintada", CREMA)
    o.caja((0, 0.02, 1.055), (0.29, 0.14, 0.012), "chapa_pintada", "#8f8b7c")
    # aparato
    o.caja((0, 0.09, 1.44), (0.135, 0.065, 0.25), "chapa_pintada", "#2b2c2c"); o.caja((0.03, 0.02, 1.60), (0.085, 0.008, 0.06), "chapa_pintada", "#8f9290")
    for i in range(12):
        o.caja((-0.005 + (i % 3) * 0.036, 0.016, 1.485 - (i // 3) * 0.034), (0.012, 0.008, 0.011), "chapa_pintada", "#a9a698")
    o.caja((0.07, 0.018, 1.245), (0.045, 0.006, 0.030), "chapa_pintada", "#74766f"); o.caja((0.085, 0.018, 1.665), (0.012, 0.010, 0.006), "oscuro")
    o.caja((-0.095, 0.02, 1.58), (0.022, 0.018, 0.020), "chapa_pintada", "#8f9290")
    g = Obra()           # el auricular va aparte: se descuelga
    g.tubo((-0.095, -0.02, 1.37), (-0.095, -0.02, 1.59), 0.014, "caucho", "#1c1c1c", lados=6)
    for z in (1.37, 1.59):
        g.tubo((-0.095, -0.035, z), (-0.095, 0.012, z), 0.030, "caucho", "#1c1c1c", 0.026, 7, True)
    g.objeto("auricular")
    P = [v(-0.095, 0.0, 1.36), v(-0.12, -0.04, 1.22), v(-0.07, -0.06, 1.16), v(0.02, -0.02, 1.20), v(0.05, 0.03, 1.26)]
    for a, b in zip(P, P[1:]):
        o.tubo(a, b, 0.007, "chapa_pintada", "#8f9290", lados=4)
    l = Obra()
    l.caja((0, -0.06, 1.812), (0.20, 0.03, 0.010), "foco_calle")
    l.objeto("luz_1")
    o.caja((0, 0.015, 1.76), (0.24, 0.006, 0.035), "chapa_pintada", CREMA)
    vacio("texto", (0, 0.006, 1.76)); vacio("lampara", (0, -0.10, 1.74)); vacio("boca", (-0.095, -0.03, 1.48))
    o.objeto("cuerpo"); fin("telefono", ((-25, 10), (35, 20)))


def reloj_pared():
    """Reloj redondo de tienda. Las agujas giran sobre Y; en cero apuntan a las doce."""
    limpiar(); o = Obra()
    o.tubo((0, 0.0, 0), (0, -0.05, 0), 0.20, "chapa_pintada", "#3a3a36", 0.20, 14)
    o.tubo((0, 0.0, 0), (0, -0.034, 0), 0.185, "chapa_pintada", "#b3a684", 0.185, 14, True)
    for i in range(12):
        a = i * np.pi / 6
        o.caja((np.sin(a) * 0.150, -0.036, np.cos(a) * 0.150), (0.005, 0.002, 0.017 if i % 3 == 0 else 0.009), "oscuro", R=rot((0, 1, 0), a))
    o.objeto("cuerpo")
    for n, l, w, y in (("hora", 0.085, 0.0075, -0.040), ("minuto", 0.135, 0.005, -0.043)):
        h = Obra(); h.caja((0, y, l * 0.42), (w, 0.0015, l * 0.58), "oscuro"); h.objeto(n)
    h = Obra(); h.caja((0, -0.046, 0.045), (0.0022, 0.001, 0.095), "chapa_pintada", ROJO); h.objeto("segundo")
    fin("reloj_pared", ((-20, 8),))


def cajas():
    """La caja de listones para cosechar, vacía. Los hongos se los pone el juego."""
    limpiar(); o = Obra()
    W, D, H = 0.26, 0.18, 0.13
    for z in (0.035, 0.105, 0.175):
        for s in (-1, 1):
            o.caja((0, s * D, z), (W, 0.006, 0.028), "madera", "#a08558"); o.caja((s * W, 0, z), (0.006, D, 0.028), "madera", "#93794e")
    for sx in (-1, 1):
        for sy in (-1, 1):
            o.caja((sx * (W - 0.02), sy * (D - 0.02), 0.105), (0.014, 0.014, 0.105), "madera", "#7c6440")
    for y in (-0.12, -0.04, 0.04, 0.12):
        o.caja((0, y, 0.012), (W, 0.035, 0.005), "madera", "#7c6440")
    o.objeto("caja"); fin("cajas", ((-30, 30),))


def risco(nombre, rx, ry, rz, semilla, n=9):
    """Bloque de granito partido: pocas caras, cantos duros, base ancha."""
    rng = np.random.default_rng(semilla)
    o = Obra()
    nivel = [(-0.25, 1.06), (0.12, 1.0), (0.50, rng.uniform(0.78, 0.92)), (0.86, rng.uniform(0.50, 0.66)), (1.0, 0.30)]
    P = []
    base = [rng.uniform(0.84, 1.12) for _ in range(n)]
    for j, (z, k) in enumerate(nivel):
        P.append([v(np.cos(6.2832 * i / n) * rx * k * base[i] * rng.uniform(0.93, 1.07), np.sin(6.2832 * i / n) * ry * k * base[i] * rng.uniform(0.93, 1.07), rz * z * (rng.uniform(0.90, 1.10) if j else 1)) for i in range(n)])
    t = 1.5
    for j in range(len(P) - 1):
        for i in range(n):
            q = (i + 1) % n
            c = [P[j][i], P[j][q], P[j + 1][q], P[j + 1][i]]
            u0 = i / n * 6.28 * (rx + ry) / 2 / t; u1 = (i + 1) / n * 6.28 * (rx + ry) / 2 / t
            o.cara(c, "granito", [(u0, c[0][2] / t), (u1, c[1][2] / t), (u1, c[2][2] / t), (u0, c[3][2] / t)], "#ffffff", [0.50 if j == 0 else 0.85] * 2 + [0.85 if j == 0 else 1.0] * 2)
    o.cara(P[-1], "granito", [(p[0] / t, p[1] / t) for p in P[-1]])
    o.objeto(nombre)


def riscos():
    limpiar()
    risco("risco_1", 1.3, 0.9, 1.1, 3); risco("risco_2", 0.7, 0.6, 0.55, 5, 7); risco("risco_3", 2.2, 1.5, 2.6, 8); risco("risco_4", 0.45, 0.35, 0.16, 9, 7)
    fin("riscos", ((-30, 14),))


def lejos():
    """Lo que se ve desde la cresta, en metros de verdad pero con cuatro triángulos: pinitos, puestos, casitas."""
    limpiar()
    for k, (r, h, c0, c1) in enumerate(((3.6, 21.0, "#1b2a1c", "#4a5c33"), (4.4, 16.0, "#1d2a20", "#55643a"), (4.2, 9.0, "#6a3f1c", "#b5702c"))):
        m = Obra()
        n = 5
        capas = [(0.06, 1.0, 0.55), (0.40, 0.72, 0.80), (0.70, 0.42, 1.0)] if k < 2 else [(0.10, 0.9, 1.0)]
        for z, w, al in capas:
            for i in range(n):
                a, b = 6.2832 * (i + z * 3) / n, 6.2832 * (i + 1 + z * 3) / n
                m.cara([(np.cos(a) * r * w, np.sin(a) * r * w, h * z), (np.cos(b) * r * w, np.sin(b) * r * w, h * z), (0, 0, h * al)], "pinito", [(0, 0), (1, 0), (0.5, 1)])
                m.c[-3:] = [srgb(c0), srgb(c0), srgb(c1)]
        m.objeto(f"pinito_{k}")
    o = Obra()
    o.caja((0, 0, 0.8), (1.6, 0.8, 0.10), "chapa_pintada", MADERA); o.techo([(-2.4, -1.6, 2.4), (2.4, -1.6, 2.4), (2.4, 1.4, 3.1), (-2.4, 1.4, 3.1)], "tejas", 0.12, "#c2a878")
    o.objeto("puestito")
    o = Obra()
    o.caja((0, 0, 1.6), (4.5, 3.2, 1.6), "chapa_pintada", CREMA)
    o.techo([(-5, -3.8, 3.1), (5, -3.8, 3.1), (5, 0, 5.2), (-5, 0, 5.2)], "tejas", 0.15, "#8a6a55"); o.techo([(5, 3.8, 3.1), (-5, 3.8, 3.1), (-5, 0, 5.2), (5, 0, 5.2)], "tejas", 0.15, "#8a6a55")
    o.objeto("casita")
    fin("lejos", ((-30, 14),))


TODO = {"telefono": telefono, "reloj_pared": reloj_pared, "cajas": cajas, "riscos": riscos, "lejos": lejos}
if __name__ == "__main__":
    for q in [a for a in sys.argv[1:] if a in TODO] or TODO:
        TODO[q]()
