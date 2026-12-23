"""Piezas sueltas para armar objetos duros: cajas, tornos, tubos. Todo con color por vértice."""
import numpy as np
from comun import *
from sdf import v, unit, ruido3
from persona import rot


MAX_LADOS, MAX_SEC = 14, 5      # presupuesto de la época: nada redondo pasa de catorce lados


class Pieza:
    def __init__(self):
        self.v, self.f, self.c, self.uv = [], [], [], []

    def _suma(self, vs, fs, color, uvs=None):
        b = len(self.v)
        self.v += [np.asarray(p, float) for p in vs]
        self.f += [tuple(b + i for i in f) for f in fs]
        col = srgb(color) if not isinstance(color, np.ndarray) else color
        self.c += [col] * len(vs) if col.ndim == 1 else list(col)
        self.uv += list(uvs) if uvs is not None else [(0, 0)] * len(vs)
        return self

    def caja(self, c, t, color, R=None, bisel=0.0):
        """t: medias medidas. Caras separadas para que el canto quede duro."""
        c, t = np.asarray(c, float), np.asarray(t, float)
        R = np.eye(3) if R is None else R
        b = min(bisel, t.min() * 0.9)
        for ax in range(3):
            for s in (-1, 1):
                a, d = (ax + 1) % 3, (ax + 2) % 3
                q = []
                for sa, sd in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
                    p = np.zeros(3)
                    p[ax], p[a], p[d] = s * t[ax], sa * (t[a] - b), sd * (t[d] - b)
                    q.append(c + R @ p)
                if s < 0:
                    q = q[::-1]
                self._suma(q, [(0, 1, 2, 3)], color, [(0, 0), (t[a] * 2, 0), (t[a] * 2, t[d] * 2), (0, t[d] * 2)])
        if b > 0:      # biseles
            for ax in range(3):
                a, d = (ax + 1) % 3, (ax + 2) % 3
                for sa in (-1, 1):
                    for sd in (-1, 1):
                        q = []
                        for sx, (ka, kd) in ((-1, (0, 1)), (1, (0, 1)), (1, (1, 0)), (-1, (1, 0))):
                            p = np.zeros(3)
                            p[ax] = sx * (t[ax] - b)
                            p[a], p[d] = sa * (t[a] - b * ka), sd * (t[d] - b * kd)
                            q.append(c + R @ p)
                        self._suma(q if sa * sd > 0 else q[::-1], [(0, 1, 2, 3)], color)
            for sx in (-1, 1):
                for sy in (-1, 1):
                    for sz in (-1, 1):
                        q = [c + R @ (np.array([sx * (t[0] - b * (i != 0)), sy * (t[1] - b * (i != 1)), sz * (t[2] - b * (i != 2))])) for i in range(3)]
                        self._suma(q if sx * sy * sz > 0 else q[::-1], [(0, 1, 2)], color)
        return self

    def torno(self, perfil, color, lados=24, c=(0, 0, 0), eje=(0, 0, 1), ruido=0.0, uv=(1, 1)):
        """perfil: [(radio, altura)] o [(radio, altura, color)]."""
        lados = min(lados, MAX_LADOS)
        c, n = np.asarray(c, float), unit(eje)
        a = unit(np.cross(n, v(0.3, 1, 0.2)))
        b = np.cross(n, a)
        vs, cs, uvs, fs = [], [], [], []
        s = 0
        for j, pr in enumerate(perfil):
            if j:
                s += np.hypot(pr[0] - perfil[j - 1][0], pr[1] - perfil[j - 1][1])
            col = srgb(pr[2]) if len(pr) > 2 else srgb(color)
            for i in range(lados + 1):
                t = 2 * np.pi * (i % lados) / lados
                r = pr[0] * (1 + (ruido * np.sin(t * 3 + j) if ruido else 0))
                vs.append(c + n * pr[1] + (a * np.cos(t) + b * np.sin(t)) * r)
                cs.append(col)
                uvs.append((i / lados * uv[0], s * uv[1]))
        L = lados + 1
        for j in range(len(perfil) - 1):
            for i in range(lados):
                fs.append((j * L + i, j * L + i + 1, (j + 1) * L + i + 1, (j + 1) * L + i))
        return self._suma(vs, fs, np.array(cs), uvs)

    def cilindro(self, a, b, r, color, r2=None, lados=14, tapas=True):
        lados = min(lados, MAX_LADOS)
        a, b = np.asarray(a, float), np.asarray(b, float)
        L = np.linalg.norm(b - a)
        r2 = r if r2 is None else r2
        p = [(r, 0), (r2, L)]
        if tapas:
            p = [(0.0001, 0), (r, 0)] + [(r, 0), (r2, L)] + [(r2, L), (0.0001, L)]
        return self.torno(p, color, lados, a, b - a)

    def tubo(self, puntos, r, color, lados=8, r_fin=None):
        lados = min(lados, 6)
        P = [np.asarray(p, float) for p in puntos]
        n = len(P)
        vs, fs = [], []
        ref = v(0.13, 0.31, 0.94)
        for i in range(n):
            d = unit(P[min(i + 1, n - 1)] - P[max(i - 1, 0)])
            if abs(d @ ref) > 0.95:
                ref = v(1, 0.1, 0)
            a = unit(np.cross(d, ref))
            b = np.cross(d, a)
            rr = r if r_fin is None else r + (r_fin - r) * i / (n - 1)
            for k in range(lados):
                t = 2 * np.pi * k / lados
                vs.append(P[i] + (a * np.cos(t) + b * np.sin(t)) * rr)
        for i in range(n - 1):
            for k in range(lados):
                k2 = (k + 1) % lados
                fs.append((i * lados + k, i * lados + k2, (i + 1) * lados + k2, (i + 1) * lados + k))
        fs.append(tuple(range(lados))[::-1])
        fs.append(tuple((n - 1) * lados + k for k in range(lados)))
        return self._suma(vs, fs, color)

    def toro(self, c, eje, R, r, color, lados=24, sec=10):
        lados, sec = min(lados, MAX_LADOS + 2), min(sec, MAX_SEC)
        c, n = np.asarray(c, float), unit(eje)
        a = unit(np.cross(n, v(0.3, 1, 0.2)))
        b = np.cross(n, a)
        P = [c + (a * np.cos(t) + b * np.sin(t)) * R for t in np.linspace(0, 2 * np.pi, lados, endpoint=False)]
        vs, fs = [], []
        for i, p in enumerate(P):
            d = unit(p - c)
            for k in range(sec):
                t = 2 * np.pi * k / sec
                vs.append(p + (d * np.cos(t) + n * np.sin(t)) * r)
        for i in range(lados):
            i2 = (i + 1) % lados
            for k in range(sec):
                k2 = (k + 1) % sec
                fs.append((i * sec + k, i2 * sec + k, i2 * sec + k2, i * sec + k2))
        return self._suma(vs, fs, color)

    def tela(self, fn, nu, nv, color, doble=False):
        """Superficie paramétrica fn(u, v) -> punto, u y v en [0, 1]."""
        vs = [fn(i / nu, j / nv) for j in range(nv + 1) for i in range(nu + 1)]
        uvs = [(i / nu, j / nv) for j in range(nv + 1) for i in range(nu + 1)]
        fs = []
        for j in range(nv):
            for i in range(nu):
                a = j * (nu + 1) + i
                fs.append((a, a + 1, a + nu + 2, a + nu + 1))
        return self._suma(vs, fs, color, uvs)

    def objeto(self, nombre, mat="pintado", rugosidad=0.7, suave=False, color="#ffffff", origen=None, sombra=0.0, metal=0.0):
        p = np.array(self.v)
        c = np.array(self.c, float)
        if sombra:
            c = c * (1 + sombra * ruido3(p, 0.25, 3, 3))[:, None]
        o = np.zeros(3) if origen is None else np.asarray(origen, float)
        m = material(mat, color, rugosidad, vertice=True, metal=metal)
        ob = malla(nombre, p - o, self.f, m, np.clip(c, 0, 1), np.array(self.uv), suave=suave)
        ob.location = Vector(o)
        if suave:
            aplicar_angulo(ob, 38)
        return ob


def aplicar_angulo(ob, grados):
    """Suavizado con cantos vivos: separa las aristas que pasan de cierto ángulo."""
    aplicar(ob, "WELD", merge_threshold=1e-5)
    aplicar(ob, "EDGE_SPLIT", split_angle=np.radians(grados))
    ob.data.polygons.foreach_set("use_smooth", np.ones(len(ob.data.polygons), dtype=bool))
