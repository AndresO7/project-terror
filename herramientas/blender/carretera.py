"""Casas, letreros y cosas de carretera, Oregón 1993. Fachada hacia -Y, origen al centro de la fachada, metros.
Uso: carretera.py [nombres] (sin nombre: todo)."""
import sys, os
sys.path.insert(0, os.path.dirname(__file__))
from taller import *
import bpy

TAM = {"tablas": 1.5, "tablas_verdes": 1.5, "tablas_crudas": 1.2, "troncos": 1.25, "tejas": 1.7, "chapa": 1.5, "cemento": 2.0, "ladrillo": 0.9, "chapa_pintada": 1.6, "madera": 0.9}
CREMA, VERDE, ROJO, OXIDO, OSCURO, MADERA = "#b7a888", "#4f6654", "#8a3b2a", "#6a4a34", "#2c2a27", "#8a7256"


class Obra:
    """Caras sueltas con UV en metros, varios materiales y sombra pintada en los vértices."""

    def __init__(self):
        self.v, self.f, self.c, self.u, self.m, self.mats = [], [], [], [], [], []

    def cara(self, P, mat, uv=None, color="#ffffff", sombra=None, R=None):
        P = [np.asarray(p, float) for p in P]
        if mat not in self.mats:
            self.mats.append(mat)
        if uv is None:
            n = np.cross(P[1] - P[0], P[2] - P[0]); e = int(np.abs(n).argmax()); t = TAM.get(mat, 1.0)
            i, j = [(1, 2), (0, 2), (0, 1)][e]
            uv = [(p[i] / t, p[j] / t) for p in P]
        b = len(self.v)
        self.v += P; self.u += uv
        col = srgb(color)
        self.c += [col * (s if sombra is not None else 1.0) for s in (sombra if sombra is not None else [1] * len(P))]
        self.f.append(tuple(range(b, b + len(P)))); self.m.append(self.mats.index(mat))

    def caja(self, c, t, mat, color="#ffffff", R=None, tono=1.0, sin=()):
        """t: medias medidas; la cara de abajo sale más oscura."""
        c, t = np.asarray(c, float), np.asarray(t, float)
        R = np.eye(3) if R is None else R
        k = TAM.get(mat, 1.0)
        for ax in range(3):
            for s in (-1, 1):
                if (ax, s) in sin:
                    continue
                a, d = [(1, 2), (0, 2), (0, 1)][ax]
                P, uv, som = [], [], []
                for sa, sd in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
                    q = np.zeros(3); q[ax], q[a], q[d] = s * t[ax], sa * t[a], sd * t[d]
                    P.append(c + R @ q); uv.append(((q[a] + c[a]) / k, (q[d] + c[d]) / k))
                    som.append(tono * (0.62 if ax == 2 and s < 0 else 1.0) * (0.80 if ax != 2 and sd < 0 else 1.0))
                self.cara(P, mat, uv, color, som)

    def muro(self, a, b, z0, z1, mat, huecos=(), color="#ffffff", alero=0.6, cumbre=None):
        """Pared de a hasta b (puntos en planta) con huecos (s0, s1, z0, z1) medidos desde a."""
        a, b = np.asarray(a, float), np.asarray(b, float)
        L = np.linalg.norm(b - a); d = (b - a) / L
        xs = sorted({0.0, L, *[h[0] for h in huecos], *[h[1] for h in huecos]})
        zs = sorted({z0, min(z0 + 0.55, z1), max(z1 - 0.35, z0), z1, *[h[2] for h in huecos], *[h[3] for h in huecos]})
        k = TAM.get(mat, 1.0)
        def som(z):
            return np.interp(z, [z0, z0 + 0.55, max(z1 - 0.35, z0 + 0.56), z1 + 0.001], [0.42, 0.92, 1.0, alero])
        for i in range(len(xs) - 1):
            for j in range(len(zs) - 1):
                x, z = (xs[i] + xs[i + 1]) / 2, (zs[j] + zs[j + 1]) / 2
                if any(h[0] < x < h[1] and h[2] < z < h[3] for h in huecos) or zs[j + 1] - zs[j] < 1e-4:
                    continue
                Q = [(xs[i], zs[j]), (xs[i + 1], zs[j]), (xs[i + 1], zs[j + 1]), (xs[i], zs[j + 1])]
                self.cara([v(*(a + d * s), h) for s, h in Q], mat, [(s / k, h / k) for s, h in Q], color, [som(h) for s, h in Q])
        if cumbre:       # triángulo del hastial
            Q = [(0, z1), (L, z1), (L / 2, cumbre)]
            self.cara([v(*(a + d * s), h) for s, h in Q], mat, [(s / k, h / k) for s, h in Q], color, [alero, alero, 0.75])

    def hueco(self, a, b, h, mat, fondo=0.10, marco="madera", color=MADERA, separado=None):
        """Ventana o puerta metida en la pared: plano al fondo, mochetas y marco que sobresale."""
        a, b = np.asarray(a, float), np.asarray(b, float)
        d = (b - a) / np.linalg.norm(b - a); n = v(d[1], -d[0], 0)       # hacia afuera
        p = lambda s, z, f: v(*(a + d * s), z) + n * f
        s0, s1, z0, z1 = h
        o = separado or self
        o.cara([p(s0, z0, -fondo), p(s1, z0, -fondo), p(s1, z1, -fondo), p(s0, z1, -fondo)], mat, [(0, 0), (1, 0), (1, 1), (0, 1)], "#ffffff", [1, 1, 0.8, 0.8])
        for q in ([(s0, z0), (s0, z1)], [(s1, z0), (s1, z1)], [(s0, z1), (s1, z1)], [(s0, z0), (s1, z0)]):
            (x0, y0), (x1, y1) = q
            self.cara([p(x0, y0, -fondo), p(x1, y1, -fondo), p(x1, y1, 0.02), p(x0, y0, 0.02)], marco, None, color, [0.45, 0.45, 0.8, 0.8])
        w = 0.07
        for x0, x1, y0, y1 in ((s0 - w, s0, z0, z1), (s1, s1 + w, z0, z1), (s0 - w, s1 + w, z1, z1 + w), (s0 - w * 1.4, s1 + w * 1.4, z0 - w, z0)):
            c = (p((x0 + x1) / 2, (y0 + y1) / 2, 0.025))
            R = np.stack([v(d[0], d[1], 0), -n, v(0, 0, 1)], 1)
            self.caja(c, ((x1 - x0) / 2, 0.03, (y1 - y0) / 2), marco, color, R)

    def tubo(self, a, b, r, mat, color="#ffffff", r2=None, lados=6, tapa=False, tono=(1.0, 1.0)):
        a, b = np.asarray(a, float), np.asarray(b, float)
        t = (b - a) / np.linalg.norm(b - a)
        x = np.cross(t, v(0, 1, 0) if abs(t[1]) < 0.9 else v(1, 0, 0)); x /= np.linalg.norm(x); y = np.cross(t, x)
        r2 = r if r2 is None else r2
        k = TAM.get(mat, 1.0); L = np.linalg.norm(b - a)
        an = [2 * np.pi * i / lados for i in range(lados + 1)]
        for i in range(lados):
            d0, d1 = x * np.cos(an[i]) + y * np.sin(an[i]), x * np.cos(an[i + 1]) + y * np.sin(an[i + 1])
            w = 6.28 * r / k
            self.cara([a + d0 * r, a + d1 * r, b + d1 * r2, b + d0 * r2], mat, [(i / lados * w, 0), ((i + 1) / lados * w, 0), ((i + 1) / lados * w, L / k), (i / lados * w, L / k)], color, [tono[0], tono[0], tono[1], tono[1]])
        if tapa:
            self.cara([b + (x * np.cos(q) + y * np.sin(q)) * r2 for q in an[:-1]], mat, None, color, [tono[1]] * lados)

    def techo(self, P, mat, grueso=0.10, color="#ffffff", uv=None):
        """Un faldón: cuatro puntos (abajo izq, abajo der, arriba der, arriba izq), con canto y cielo raso."""
        P = [np.asarray(p, float) for p in P]
        L, H = np.linalg.norm(P[1] - P[0]), np.linalg.norm(P[3] - P[0]); k = TAM[mat]
        self.cara(P, mat, [(0, 0), (L / k, 0), (L / k, H / k), (0, H / k)], color, [0.85, 0.85, 1.0, 1.0])
        g = v(0, 0, -grueso)
        self.cara([p + g for p in P], "madera", None, "#6a5844", [0.5] * 4)
        for i in range(4):
            a, b = P[i], P[(i + 1) % 4]
            self.cara([a, b, b + g, a + g], "madera", None, "#7a6a54", [0.95, 0.95, 0.7, 0.7])

    def objeto(self, nombre):
        ob = malla(nombre, self.v, self.f, None, np.clip(self.c, 0, 1), np.array(self.u), False, [material(m, "#8a8070", 0.9) for m in self.mats], self.m)
        return ob


def vacio(nombre, p):
    e = bpy.data.objects.new(nombre, None)
    e.location = p
    bpy.context.scene.collection.objects.link(e)


def fin(nombre, vistas=((-25, 14), (150, 18))):
    exportar(nombre)
    vista_previa(nombre, vistas, tam=420, muestras=6)


# ------------------------------------------------------------------ casas
def tienda():
    limpiar()
    o = Obra()
    W, D, H = 4.5, 6.0, 3.0
    hf = [(0.6, 3.3, 0.95, 2.35), (4.0, 5.0, 0.22, 2.35), (5.7, 8.4, 0.95, 2.35)]
    o.muro((-W, 0), (W, 0), 0, H, "tablas", hf, alero=0.45)
    o.hueco((-W, 0), (W, 0), hf[0], "vitrina"); o.hueco((-W, 0), (W, 0), hf[1], "puerta"); o.hueco((-W, 0), (W, 0), hf[2], "vitrina")
    hl = [(2.2, 3.4, 1.1, 2.2)]
    o.muro((W, 0), (W, D), 0, H + 0.1, "tablas", hl); o.hueco((W, 0), (W, D), hl[0], "ventana")
    o.muro((-W, D), (-W, 0), 0, H + 0.1, "tablas", hl); o.hueco((-W, D), (-W, 0), hl[0], "ventana")
    o.muro((W, D), (-W, D), 0, 2.7, "tablas")
    # frente falso, como en las tiendas viejas
    o.muro((-W - 0.15, -0.06), (W + 0.15, -0.06), 2.95, 4.35, "tablas_verdes", alero=1.0)
    o.muro((-1.9, -0.06), (1.9, -0.06), 4.35, 4.75, "tablas_verdes", alero=1.0)
    o.muro((W + 0.15, 0.12), (-W - 0.15, 0.12), 2.95, 4.35, "tablas_crudas", alero=1.0)
    for x0, x1, z in ((-W - 0.22, -1.9, 4.39), (1.9, W + 0.22, 4.39), (-2.0, 2.0, 4.79)):
        o.caja(((x0 + x1) / 2, 0.03, z), ((x1 - x0) / 2, 0.15, 0.045), "madera", CREMA)
    for x in (-W - 0.17, W + 0.17):
        o.caja((x, 0.03, 3.65), (0.03, 0.10, 0.72), "madera", CREMA)
    o.caja((0, -0.10, 3.70), (3.35, 0.035, 0.42), "chapa_pintada", CREMA)
    vacio("texto", (0, -0.150, 3.70))
    o.techo([(W + 0.2, D + 0.3, 2.85), (-W - 0.2, D + 0.3, 2.85), (-W - 0.2, 0.1, 3.6), (W + 0.2, 0.1, 3.6)], "tejas")
    for s in (-1, 1):       # hastiales bajo la caída
        o.cara([(s * W, 0, 3.05), (s * W, D, 2.65), (s * W, D, 2.80), (s * W, 0, 3.52)], "tablas", None, "#ffffff", [0.6] * 4)
    # porche
    o.caja((0, -0.95, 0.10), (W, 0.95, 0.10), "tablas_crudas", "#c9bda6")
    o.caja((-0.0, -2.10, 0.05), (0.9, 0.22, 0.05), "cemento")
    o.techo([(-W - 0.15, -2.15, 2.62), (W + 0.15, -2.15, 2.62), (W + 0.15, -0.05, 3.02), (-W - 0.15, -0.05, 3.02)], "tejas", 0.08)
    for x in (-4.3, -1.55, 1.55, 4.3):
        o.caja((x, -1.85, 1.38), (0.06, 0.06, 1.22), "madera", CREMA)
        for s in (-1, 1):
            if abs(x + s * 0.3) < 4.5:
                o.cara([(x, -1.86, 2.25), (x + s * 0.36, -1.86, 2.56), (x + s * 0.26, -1.86, 2.60), (x, -1.86, 2.40)], "madera", None, CREMA)
    # banca, hielera grande, costales
    o.caja((-3.2, -0.42, 0.64), (0.75, 0.20, 0.025), "madera", MADERA); o.caja((-3.2, -0.22, 0.95), (0.75, 0.02, 0.13), "madera", MADERA)
    for x in (-3.8, -2.6):
        o.caja((x, -0.42, 0.42), (0.03, 0.18, 0.21), "madera", MADERA)
    o.caja((3.15, -0.48, 0.95), (0.80, 0.38, 0.75), "chapa_pintada", "#a9a48f"); o.caja((3.15, -0.50, 1.72), (0.83, 0.41, 0.035), "chapa_pintada", "#7f7c6e")
    vacio("texto_hielo", (3.15, -0.868, 1.25))
    vacio("texto_cerrado", (0.0, 0.045, 1.72))
    o.caja((1.05, -0.45, 0.34), (0.14, 0.14, 0.14), "chapa_pintada", ROJO)
    for i, (x, y) in enumerate(((-1.35, -0.35), (-1.42, -0.62))):
        o.caja((x, y, 0.32 + i * 0.02), (0.22, 0.14, 0.11), "cemento", "#c9b68e", rot((0, 0, 1), 0.3 - i * 0.7))
    o.tubo((2.6, 4.0, 2.9), (2.6, 4.0, 4.3), 0.11, "chapa_pintada", "#6a665c", tapa=True)
    o.tubo((-4.44, -0.10, 2.9), (-4.44, -0.10, 0.1), 0.04, "chapa_pintada", "#8a8676", lados=5)
    o.caja((-4.95, 3.2, 0.55), (0.28, 0.5, 0.55), "chapa_pintada", "#6d7a70")
    o.objeto("casa")
    vacio("lampara", (0, -1.0, 2.55))
    fin("tienda")


def cabana():
    limpiar()
    o = Obra(); luz = Obra()
    W, D, H, C = 3.0, 8.0, 2.6, 4.3
    hf = [(0.8, 2.2, 1.0, 2.1), (3.7, 4.6, 0.2, 2.2)]
    o.muro((-W, 0), (W, 0), 0, H, "troncos", hf, cumbre=C, alero=0.6)
    o.hueco((-W, 0), (W, 0), hf[0], "ventana_luz", separado=luz); o.hueco((-W, 0), (W, 0), hf[1], "puerta")
    hl = [(1.6, 2.8, 1.0, 2.1), (5.2, 6.4, 1.0, 2.1)]
    luz2 = Obra()
    o.muro((W, 0), (W, D), 0, H, "troncos", hl); o.hueco((W, 0), (W, D), hl[0], "ventana_luz", separado=luz2); o.hueco((W, 0), (W, D), hl[1], "ventana")
    o.muro((-W, D), (-W, 0), 0, H, "troncos", hl); o.hueco((-W, D), (-W, 0), hl[0], "ventana"); o.hueco((-W, D), (-W, 0), hl[1], "ventana_luz", separado=luz2)
    o.muro((W, D), (-W, D), 0, H, "troncos", cumbre=C)
    e, zb = 0.55, H - 0.55 * (C - H) / W
    for s in (-1, 1):
        P = [(s * (W + e), -1.9, zb), (s * (W + e), D + 0.4, zb), (0, D + 0.4, C + 0.06), (0, -1.9, C + 0.06)]
        o.techo(P if s > 0 else [P[1], P[0], P[3], P[2]], "tejas", 0.12)
        for y in (-1.86, D + 0.36):
            o.cara([(s * (W + e), y, zb - 0.02), (0, y, C + 0.04), (0, y, C - 0.20), (s * (W + e), y, zb - 0.22)], "madera", None, "#8a7a60")
        o.caja((s * 2.75, -1.65, (zb + 0.55) / 2 + 0.12), (0.09, 0.09, (zb + 0.55) / 2 - 0.05), "madera", "#8a7458")
        o.caja((s * 1.95, -1.65, 0.95), (0.80, 0.035, 0.035), "madera", "#8a7458"); o.caja((s * 1.95, -1.65, 0.55), (0.80, 0.025, 0.025), "madera", "#8a7458")
    o.caja((0, -1.65, zb + 0.34), (W, 0.08, 0.09), "madera", "#8a7458")
    o.caja((0, -0.92, 0.09), (W, 0.92, 0.09), "tablas_crudas", "#b8a88e")
    o.caja((0.4, -2.05, 0.05), (0.6, 0.2, 0.05), "piedra")
    o.caja((W + 0.42, 4.0, 2.4), (0.42, 0.6, 2.4), "ladrillo"); o.caja((W + 0.42, 4.0, 4.85), (0.30, 0.42, 0.55), "ladrillo"); o.caja((W + 0.42, 4.0, 5.42), (0.38, 0.5, 0.05), "cemento")
    for k in range(3):        # leña contra la pared
        for i in range(8 - k):
            o.tubo((-W - 0.05, 2.9 + i * 0.27 + k * 0.13, 0.15 + k * 0.23), (-W - 0.62, 2.9 + i * 0.27 + k * 0.13, 0.15 + k * 0.23), 0.12, "corteza_seca", "#b09a7c", lados=5, tapa=True)
    o.caja((-1.6, -0.55, 0.62), (0.28, 0.26, 0.03), "madera", MADERA); o.caja((-1.6, -0.30, 0.95), (0.28, 0.03, 0.32), "madera", MADERA)
    for x in (-1.85, -1.35):
        o.caja((x, -0.55, 0.40), (0.03, 0.26, 0.22), "madera", MADERA)
    o.objeto("casa"); luz.objeto("luz_1"); luz2.objeto("luz_2")
    vacio("lampara", (1.95, -0.22, 2.25))
    fin("cabana")


def cobertizo():
    limpiar()
    o = Obra()
    h = [(0.9, 2.1, 0.02, 2.0)]
    o.muro((-1.5, 0), (1.5, 0), 0, 2.45, "tablas_crudas", h); o.hueco((-1.5, 0), (1.5, 0), h[0], "oscuro", 0.5, "madera", OXIDO)
    o.muro((1.5, 0), (1.5, 2.5), 0, 2.2, "tablas_crudas"); o.muro((-1.5, 2.5), (-1.5, 0), 0, 2.2, "tablas_crudas"); o.muro((1.5, 2.5), (-1.5, 2.5), 0, 2.0, "tablas_crudas")
    for s in (-1, 1):
        o.cara([(s * 1.5, 0, 2.2), (s * 1.5, 2.5, 2.0), (s * 1.5, 2.5, 2.02), (s * 1.5, 0, 2.5)], "tablas_crudas", None, "#ffffff", [0.6] * 4)
    o.techo([(1.8, 2.85, 2.02), (-1.8, 2.85, 2.02), (-1.8, -0.35, 2.62), (1.8, -0.35, 2.62)], "chapa", 0.05)
    R = rot((0, 0, 1), -1.9)
    o.caja(v(-0.62, -0.02, 1.0) + R @ v(0.58, 0, 0), (0.58, 0.025, 0.96), "tablas_crudas", "#b8ad98", R)
    o.objeto("casa")
    fin("cobertizo")


def casa_rodante():
    limpiar()
    o = Obra(); luz = Obra()
    L, W, z0 = 2.75, 1.1, 0.55
    perfil = [(-L, z0 + 0.25), (-L + 0.10, z0), (L - 0.10, z0), (L, z0 + 0.30), (L, z0 + 1.30), (L - 0.35, z0 + 1.80), (L - 0.80, z0 + 1.95), (-L + 0.70, z0 + 1.95), (-L + 0.20, z0 + 1.75), (-L, z0 + 1.35)]
    n = len(perfil)
    som = lambda z: np.interp(z, [z0, z0 + 0.4, z0 + 1.95], [0.5, 0.9, 1.0])
    for i in range(n):
        (x0, a), (x1, b) = perfil[i], perfil[(i + 1) % n]
        o.cara([(x0, -W, a), (x1, -W, b), (x1, W, b), (x0, W, a)], "chapa_pintada", [(0, x0 / 1.6 + a), (0, x1 / 1.6 + b), (1.4, x1 / 1.6 + b), (1.4, x0 / 1.6 + a)], CREMA, [som(a), som(b), som(b), som(a)])
    for s in (-1, 1):
        o.cara([(x, s * W, z) for x, z in perfil], "chapa_pintada", [(x / 1.6, z / 1.6) for x, z in perfil], CREMA, [som(z) for x, z in perfil])
        for z, g, c in ((z0 + 0.72, 0.09, "#a0643a"), (z0 + 0.56, 0.035, "#6d4a34")):
            o.cara([(-L + 0.01, s * (W + 0.006), z - g), (L - 0.01, s * (W + 0.006), z - g), (L - 0.01, s * (W + 0.006), z + g), (-L + 0.01, s * (W + 0.006), z + g)], "chapa_pintada", None, c)
    def vent(x0, x1, za, zb, a_, mat):
        a_.cara([(x0, -W - 0.012, za), (x1, -W - 0.012, za), (x1, -W - 0.012, zb), (x0, -W - 0.012, zb)], mat, [(0, 0), (1, 0), (1, 1), (0, 1)])
        o.caja(((x0 + x1) / 2, -W - 0.01, zb + 0.03), ((x1 - x0) / 2 + 0.05, 0.03, 0.03), "chapa_pintada", "#8f8a7a")
    vent(-2.2, -0.9, z0 + 0.95, z0 + 1.55, luz, "ventana_tele"); vent(1.4, 2.3, z0 + 0.95, z0 + 1.55, o, "ventana")
    o.cara([(0.0, -W - 0.014, z0 + 0.05), (0.66, -W - 0.014, z0 + 0.05), (0.66, -W - 0.014, z0 + 1.72), (0.0, -W - 0.014, z0 + 1.72)], "chapa_pintada", None, "#9a8f76")
    o.cara([(0.12, -W - 0.018, z0 + 1.05), (0.54, -W - 0.018, z0 + 1.05), (0.54, -W - 0.018, z0 + 1.5), (0.12, -W - 0.018, z0 + 1.5)], "ventana", [(0, 0), (1, 0), (1, 1), (0, 1)])
    o.caja((0.33, -W - 0.32, 0.22), (0.38, 0.24, 0.05), "madera", MADERA); o.caja((0.33, -W - 0.32, 0.09), (0.30, 0.2, 0.09), "cemento")
    for s in (-1, 1):
        o.tubo((-0.75, s * (W - 0.22), 0.34), (-0.75, s * (W - 0.02), 0.34), 0.34, "caucho", OSCURO, lados=10, tapa=True)
        o.tubo((-0.75, s * (W - 0.03), 0.34), (-0.75, s * (W + 0.005), 0.34), 0.17, "chapa_pintada", "#8f8a7a", lados=8, tapa=True)
        o.caja((2.2, s * 0.7, 0.28), (0.15, 0.15, 0.28), "cemento"); o.caja((-2.3, s * 0.7, 0.28), (0.15, 0.15, 0.28), "cemento")
    o.tubo((L - 0.1, 0.35, z0), (L + 0.9, 0, z0 - 0.05), 0.045, "chapa_pintada", OXIDO, lados=4); o.tubo((L - 0.1, -0.35, z0), (L + 0.9, 0, z0 - 0.05), 0.045, "chapa_pintada", OXIDO, lados=4)
    # toldo a rayas, caído de un lado
    o.cara([(-2.4, -W, z0 + 1.80), (1.0, -W, z0 + 1.80), (1.0, -W - 1.6, z0 + 1.30), (-2.4, -W - 1.6, z0 + 1.12)], "tablas_verdes", None, "#ffffff", [0.7, 0.7, 1, 1])
    o.tubo((-2.36, -W - 1.56, 0), (-2.36, -W - 1.56, z0 + 1.13), 0.02, "chapa_pintada", "#8f8a7a", lados=4); o.tubo((0.96, -W - 1.56, 0), (0.96, -W - 1.56, z0 + 1.31), 0.02, "chapa_pintada", "#8f8a7a", lados=4)
    o.tubo((-1.4, 0.3, z0 + 1.95), (-1.4, 0.3, z0 + 2.75), 0.015, "chapa_pintada", "#8f8a7a", lados=4); o.tubo((-1.8, 0.3, z0 + 2.7), (-1.0, 0.3, z0 + 2.75), 0.012, "chapa_pintada", "#8f8a7a", lados=4)
    o.objeto("casa"); luz.objeto("luz_1")
    fin("casa_rodante")


# ------------------------------------------------------------------ letreros y postes
def letreros():
    limpiar(); o = Obra(); p = Obra()
    o.tubo((-0.55, 0, 0), (-0.55, 0, 5.5), 0.075, "chapa_pintada", "#7a766a", lados=7, tapa=True, tono=(0.5, 1)); o.tubo((0.55, 0, 0), (0.55, 0, 5.5), 0.075, "chapa_pintada", "#7a766a", lados=7, tapa=True, tono=(0.5, 1))
    o.caja((0, 0, 0.10), (0.95, 0.35, 0.14), "cemento")
    o.caja((0, 0, 4.75), (1.16, 0.14, 0.66), "chapa_pintada", ROJO); o.caja((0, 0, 3.72), (0.80, 0.11, 0.24), "chapa_pintada", ROJO)
    for s in (-1, 1):
        for (c, w, h, y) in ((4.75, 1.06, 0.56, 0.145), (3.72, 0.73, 0.18, 0.115)):
            p.cara([(-w * s, y * -s, c - h), (w * s, y * -s, c - h), (w * s, y * -s, c + h), (-w * s, y * -s, c + h)], "panel_luz", [(0, 0), (1, 0), (1, 1), (0, 1)], "#ffffff", [0.8, 1.0, 0.9, 1.0])
    o.objeto("cuerpo"); p.objeto("luz_1")
    vacio("texto", (0, -0.150, 4.75)); vacio("texto_2", (0, -0.120, 3.72)); fin("letrero_alto", ((-25, 8),))

    limpiar(); o = Obra()
    for s in (-1, 1):
        o.caja((s * 0.55, 0.05, 1.10), (0.045, 0.045, 1.10), "madera", "#8f8068")
    o.caja((0, 0, 1.90), (0.80, 0.012, 0.35), "chapa_pintada", "#3f6b4e")
    for (a, b, c, d) in ((0, 0.31, 0.75, 0.010), (0, -0.31, 0.75, 0.010), (0.745, 0, 0.010, 0.31), (-0.745, 0, 0.010, 0.31)):
        o.caja((a, -0.013, 1.90 + b), (c, 0.002, d), "chapa_pintada", CREMA)
    o.objeto("cuerpo"); vacio("texto", (0, -0.020, 1.90)); fin("letrero_carretera", ((-25, 8),))

    limpiar(); o = Obra()
    o.caja((-0.02, 0.05, 0.75), (0.05, 0.035, 0.90), "madera", "#7d6a50", rot((0, 1, 0), 0.03))
    for i in range(4):
        o.caja((0.015 * (i % 2), 0, 1.08 + i * 0.205), (0.60 - 0.02 * (i % 3), 0.014, 0.098), "madera", ["#c0a57c", "#a98f68", "#b89c72", "#9f8660"][i], rot((0, 1, 0), 0.02 * (i % 2) - 0.012))
    o.objeto("cuerpo"); vacio("texto", (0, -0.022, 1.39)); fin("letrero_madera", ((-25, 8),))

    limpiar(); o = Obra()
    o.caja((0, 0.04, 0.60), (0.035, 0.03, 0.75), "madera", "#7d6a50")
    P = [(-0.42, 0.13), (0.30, 0.13), (0.48, 0.0), (0.30, -0.13), (-0.42, -0.13)]
    for y in (-0.005, 0.012):
        o.cara([(x, y, 1.15 + z) for x, z in P], "madera", None, "#b89c72")
    o.objeto("cuerpo"); vacio("texto", (-0.03, -0.012, 1.15)); fin("letrero_flecha", ((-25, 8),))


def postes():
    limpiar(); o = Obra(); l = Obra()
    o.tubo((0, 0, -0.3), (0.04, 0.02, 8.0), 0.15, "corteza_seca", "#a89a84", 0.10, 7, True, (0.5, 1.0))
    o.caja((0.04, 0, 7.45), (0.95, 0.05, 0.06), "madera", "#8a7a62")
    for x in (-0.85, -0.45, 0.50, 0.90):
        o.tubo((x + 0.02, 0, 7.50), (x + 0.02, 0, 7.66), 0.035, "chapa_pintada", "#5f7a70", 0.02, 5, True)
    for i, x in enumerate((-0.85, -0.45, 0.90)):
        vacio(f"cable_{i + 1}", (x + 0.02, 0, 7.66))
    o.tubo((0.03, -0.10, 6.3), (0.03, -1.25, 6.75), 0.03, "chapa_pintada", "#7f7c70", lados=5); o.tubo((0.03, -0.12, 6.75), (0.03, -0.9, 6.62), 0.015, "chapa_pintada", "#7f7c70", lados=4)
    o.tubo((0.03, -1.35, 6.80), (0.03, -1.35, 6.62), 0.07, "chapa_pintada", "#8a8778", 0.24, 8)
    l.tubo((0.03, -1.35, 6.64), (0.03, -1.35, 6.50), 0.13, "foco_calle", "#ffffff", 0.09, 7, True)
    o.objeto("cuerpo"); l.objeto("luz_1"); vacio("lampara", (0.03, -1.35, 6.45)); fin("poste_luz", ((-60, 5),))

    limpiar(); o = Obra()
    pf = [(0.0, 0.42), (-0.055, 0.47), (-0.055, 0.53), (0.0, 0.58), (-0.055, 0.63), (-0.055, 0.69), (0.0, 0.74)]
    for (y0, a), (y1, b) in zip(pf, pf[1:]):
        o.cara([(-2, y0, a), (2, y0, a), (2, y1, b), (-2, y1, b)], "chapa_pintada", [(0, a * 2), (2.5, a * 2), (2.5, b * 2), (0, b * 2)], "#8d8e88", [0.75 + 0.25 * (y0 < 0), 0.75 + 0.25 * (y0 < 0), 0.75 + 0.25 * (y1 < 0), 0.75 + 0.25 * (y1 < 0)])
    for x in (-1, 1):
        o.caja((x, 0.10, 0.32), (0.08, 0.09, 0.42), "madera", "#8a7a62")
    o.objeto("cuerpo"); fin("guardarrail", ((-25, 14),))


def surtidor():
    limpiar(); o = Obra()
    o.caja((0, 0, 0.09), (1.3, 0.55, 0.09), "cemento")
    o.caja((0, 0, 0.78), (0.34, 0.24, 0.60), "chapa_pintada", ROJO); o.caja((0, 0, 1.62), (0.33, 0.21, 0.25), "chapa_pintada", CREMA)
    for s in (-1, 1):
        o.cara([(-0.25, s * 0.215, 1.45), (0.25, s * 0.215, 1.45), (0.25, s * 0.215, 1.80), (-0.25, s * 0.215, 1.80)], "oscuro", None, "#4a4d4c")
        o.cara([(-0.20, s * 0.220, 1.56), (0.20, s * 0.220, 1.56), (0.20, s * 0.220, 1.68), (-0.20, s * 0.220, 1.68)], "chapa_pintada", None, "#8f8870")
    o.tubo((0, 0, 1.87), (0, 0, 1.95), 0.10, "chapa_pintada", "#7a766a", lados=8); o.tubo((0, -0.09, 2.13), (0, 0.09, 2.13), 0.20, "chapa_pintada", CREMA, lados=10, tapa=True); o.tubo((0, 0.09, 2.13), (0, -0.09, 2.13), 0.20, "chapa_pintada", CREMA, lados=10, tapa=True)
    P = [v(0.36, 0, 1.15), v(0.48, -0.05, 0.80), v(0.52, -0.10, 0.42), v(0.44, -0.14, 0.50), v(0.38, -0.10, 1.00)]
    for a, b in zip(P, P[1:]):
        o.tubo(a, b, 0.02, "caucho", OSCURO, lados=5)
    o.caja((0.38, 0, 1.10), (0.03, 0.05, 0.10), "chapa_pintada", "#5a574e")
    for x in (-1.05, 1.05):
        o.tubo((x, 0, 0.18), (x, 0, 0.95), 0.07, "chapa_pintada", "#b08a3a", lados=7, tapa=True)
    o.objeto("cuerpo"); fin("surtidor", ((-30, 14),))


def menudos():
    """Buzón, bidón, neumáticos y nevera de playa, cada uno por su nombre."""
    limpiar()
    o = Obra()
    o.caja((0, 0, 0.55), (0.05, 0.05, 0.60), "madera", "#8a7a62")
    pf = [(-0.09, 1.12), (0.09, 1.12), (0.09, 1.24), (0.055, 1.31), (-0.055, 1.31), (-0.09, 1.24)]
    for i in range(6):
        (a, b), (c, d) = pf[i], pf[(i + 1) % 6]
        o.cara([(a, -0.26, b), (c, -0.26, d), (c, 0.22, d), (a, 0.22, b)], "chapa_pintada", None, "#8f9290", [0.8 + 0.2 * (b > 1.2)] * 4)
    for y in (-0.26, 0.22):
        o.cara([(a, y, b) for a, b in pf], "chapa_pintada", None, "#7f827f")
    o.caja((0.10, -0.05, 1.33), (0.006, 0.05, 0.025), "chapa_pintada", ROJO); o.caja((0.10, 0.0, 1.27), (0.006, 0.008, 0.07), "chapa_pintada", ROJO)
    o.objeto("buzon")
    o = Obra()
    o.tubo((0, 0, 0), (0, 0, 0.88), 0.29, "chapa_pintada", "#4d5f6b", lados=10, tapa=True, tono=(0.5, 1.0))
    for z in (0.29, 0.59):
        o.tubo((0, 0, z - 0.015), (0, 0, z + 0.015), 0.302, "chapa_pintada", "#6a7a84", lados=10)
    o.objeto("bidon")
    o = Obra()
    for k, (x, y) in enumerate(((0, 0), (0.05, 0.03), (-0.03, 0.05))):
        z = k * 0.21
        for i in range(10):
            a, b = i * 0.6283, (i + 1) * 0.6283
            d0, d1 = v(np.cos(a), np.sin(a), 0), v(np.cos(b), np.sin(b), 0); c = v(x, y, z)
            pr = [(0.20, 0.03), (0.30, 0.0), (0.34, 0.05), (0.34, 0.15), (0.30, 0.20), (0.20, 0.17)]
            for (r0, h0), (r1, h1) in zip(pr, pr[1:]):
                o.cara([c + d0 * r0 + v(0, 0, h0), c + d1 * r0 + v(0, 0, h0), c + d1 * r1 + v(0, 0, h1), c + d0 * r1 + v(0, 0, h1)], "caucho", None, "#35322e", [0.7 if h0 < 0.05 else 1.0] * 4)
    o.objeto("neumaticos")
    o = Obra()
    o.caja((0, 0, 0.17), (0.31, 0.18, 0.16), "chapa_pintada", "#3f5f7a"); o.caja((0, 0, 0.36), (0.32, 0.19, 0.035), "chapa_pintada", "#b0a890")
    o.objeto("hielera")
    exportar("menudos")


TODO = {"tienda": tienda, "cabana": cabana, "cobertizo": cobertizo, "casa_rodante": casa_rodante, "letreros": letreros, "postes": postes, "surtidor": surtidor, "menudos": menudos}
if __name__ == "__main__":
    for q in [a for a in sys.argv[1:] if a in TODO] or TODO:
        TODO[q]()
