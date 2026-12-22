"""Modelado por campos de distancia (SDF): se suman volúmenes suaves y se
convierten en malla. Coordenadas de Blender: x derecha, y adelante, z arriba, metros."""
import numpy as np
from scipy.ndimage import map_coordinates

LEJOS = 1.0


def v(*a):
    return np.array(a, dtype=float)


def unit(a):
    a = np.asarray(a, dtype=float)
    return a / max(np.linalg.norm(a), 1e-9)


def ruido3(p, escala, semilla=0, octavas=2):
    """Ruido barato y suave: suma de senos en direcciones al azar. p: (...,3) -> [-1,1]."""
    rng = np.random.default_rng(semilla)
    r = np.zeros(p.shape[:-1])
    amp, tot = 1.0, 0.0
    f = 2 * np.pi / escala
    for _ in range(octavas):
        for _ in range(5):
            d = unit(rng.normal(size=3)) * f * rng.uniform(0.6, 1.3)
            r += amp * np.sin(p @ d + rng.uniform(0, 6.28))
            tot += amp
        f *= 2.1
        amp *= 0.5
    return r / tot * 1.6


class Campo:
    """Lista de operaciones que se evalúan sobre una rejilla."""

    def __init__(self, paso=0.008, k=0.03):
        self.paso, self.k = paso, k
        self.ops = []
        self.cajas = []
        self.deform = []

    # --- primitivas ---
    def _agregar(self, fn, lo, hi, color, k, modo):
        k = self.k if k is None else k
        self.ops.append((fn, np.minimum(lo, hi), np.maximum(lo, hi), color, k, modo))
        if modo == "une":
            self.cajas.append((np.minimum(lo, hi), np.maximum(lo, hi)))
        return self

    def capsula(self, a, b, ra, rb=None, color=(1, 1, 1), k=None, modo="une", aplasta=None):
        """Cono redondeado de a hasta b. aplasta=(normal, factor) lo achata en esa dirección."""
        a, b = np.asarray(a, float), np.asarray(b, float)
        rb = ra if rb is None else rb
        ab = b - a
        L2 = max(ab @ ab, 1e-12)

        def fn(p):
            t = np.clip(((p - a) @ ab) / L2, 0, 1)
            q = p - (a + t[..., None] * ab)
            if aplasta is not None:
                n, f = unit(aplasta[0]), aplasta[1]
                q = q + (q @ n)[..., None] * n * (1 / f - 1)
            return np.sqrt((q * q).sum(-1)) - (ra + (rb - ra) * t)

        r = max(ra, rb)
        return self._agregar(fn, np.minimum(a, b) - r, np.maximum(a, b) + r, color, k, modo)

    def cadena(self, puntos, radios, **kw):
        for i in range(len(puntos) - 1):
            self.capsula(puntos[i], puntos[i + 1], radios[i], radios[i + 1], **kw)
        return self

    def elipsoide(self, c, r, ejes=None, color=(1, 1, 1), k=None, modo="une"):
        """ejes: matriz 3x3 con los ejes locales en columnas."""
        c, r = np.asarray(c, float), np.asarray(r, float)
        R = np.eye(3) if ejes is None else np.asarray(ejes, float)

        def fn(p):
            q = (p - c) @ R
            k0 = np.sqrt(((q / r) ** 2).sum(-1))
            k1 = np.sqrt(((q / (r * r)) ** 2).sum(-1))
            return k0 * (k0 - 1) / np.maximum(k1, 1e-9)

        m = np.abs(R) @ r
        return self._agregar(fn, c - m, c + m, color, k, modo)

    def caja(self, c, r, redondeo=0.01, ejes=None, color=(1, 1, 1), k=None, modo="une"):
        c, r = np.asarray(c, float), np.asarray(r, float)
        R = np.eye(3) if ejes is None else np.asarray(ejes, float)

        def fn(p):
            q = np.abs((p - c) @ R) - (r - redondeo)
            return (np.sqrt((np.maximum(q, 0) ** 2).sum(-1))
                    + np.minimum(q.max(-1), 0) - redondeo)

        m = np.abs(R) @ r
        return self._agregar(fn, c - m, c + m, color, k, modo)

    def toro(self, c, eje, R, r, color=(1, 1, 1), k=None, modo="une"):
        c, n = np.asarray(c, float), unit(eje)

        def fn(p):
            q = p - c
            h = q @ n
            rad = np.sqrt(np.maximum((q * q).sum(-1) - h * h, 0))
            return np.sqrt((rad - R) ** 2 + h * h) - r

        m = R + r
        return self._agregar(fn, c - m, c + m, color, k, modo)

    def semiespacio(self, c, n, k=0.004):
        """Conserva lo que queda del lado de -n."""
        c, n = np.asarray(c, float), unit(n)
        self.ops.append((lambda p: (p - c) @ n, None, None, None, k, "corta"))
        return self

    def deformar(self, fn):
        """fn(p) -> desplazamiento en metros que se suma a la distancia."""
        self.deform.append(fn)
        return self

    # --- evaluación ---
    def evaluar(self, margen=0.03):
        s = self.paso
        lo = np.min([c[0] for c in self.cajas], axis=0) - margen
        hi = np.max([c[1] for c in self.cajas], axis=0) + margen
        n = np.ceil((hi - lo) / s).astype(int) + 1
        ejes = [lo[i] + s * np.arange(n[i]) for i in range(3)]
        d = np.full(n, LEJOS, dtype=np.float64)
        col = np.zeros((*n, 3))
        for fn, a, b, color, k, modo in self.ops:
            if a is None:
                sl = (slice(None),) * 3
            else:
                m = 2 * k + 3 * s
                i0 = np.clip(np.floor((a - m - lo) / s).astype(int), 0, n)
                i1 = np.clip(np.ceil((b + m - lo) / s).astype(int) + 1, 0, n)
                sl = tuple(slice(i0[i], i1[i]) for i in range(3))
            P = np.stack(np.meshgrid(*[ejes[i][sl[i]] for i in range(3)], indexing="ij"), -1)
            if P.size == 0:
                continue
            di, dd = fn(P), d[sl]
            k = max(k, 1e-5)
            if modo == "une":
                h = np.clip(0.5 + 0.5 * (dd - di) / k, 0, 1)
                d[sl] = dd * (1 - h) + di * h - k * h * (1 - h)
                hc = np.clip(0.5 + 1.5 * (dd - di) / k, 0, 1)[..., None]
                col[sl] = col[sl] * (1 - hc) + np.asarray(color) * hc
            elif modo == "resta":
                h = np.clip(0.5 - 0.5 * (dd + di) / k, 0, 1)
                d[sl] = dd * (1 - h) - di * h + k * h * (1 - h)
                if color is not None:
                    hc = np.clip(0.5 - 1.5 * (dd + di) / k, 0, 1)[..., None]
                    col[sl] = col[sl] * (1 - hc) + np.asarray(color) * hc
            elif modo == "corta":
                h = np.clip(0.5 - 0.5 * (dd - di) / k, 0, 1)
                d[sl] = dd * (1 - h) + di * h + k * h * (1 - h)
            elif modo == "pinta":
                hc = np.clip(0.5 - di / k, 0, 1)[..., None]
                col[sl] = col[sl] * (1 - hc) + np.asarray(color) * hc
        if self.deform:
            P = np.stack(np.meshgrid(*ejes, indexing="ij"), -1)
            cerca = np.abs(d) < 0.04
            q = P[cerca]
            for f in self.deform:
                d[cerca] += f(q)
        self.d, self.col, self.lo = d, col, lo
        return self

    def muestrear(self, campo, p):
        q = (np.asarray(p) - self.lo) / self.paso
        if campo.ndim == 3:
            return map_coordinates(campo, q.T, order=1, mode="nearest")
        return np.stack([map_coordinates(campo[..., i], q.T, order=1, mode="nearest")
                         for i in range(campo.shape[-1])], -1)

    def malla(self, margen=0.03):
        """Devuelve (vértices, caras)."""
        from skimage.measure import marching_cubes
        self.evaluar(margen)
        vv, ff, _, _ = marching_cubes(self.d, 0.0, spacing=(self.paso,) * 3)
        return vv + self.lo, ff[:, ::-1]

    def colorear(self, verts, normales, oclusion=0.65):
        """Color del campo por vértice, oscurecido en los pliegues."""
        c = self.muestrear(self.col, verts)
        if oclusion > 0:
            ao = np.ones(len(verts))
            for h, w in ((0.012, 0.5), (0.03, 0.5)):
                dd = self.muestrear(self.d, verts + normales * h)
                ao -= w * np.clip(1 - dd / h, 0, 1)
            c = c * (1 - oclusion * (1 - np.clip(ao, 0, 1)))[:, None]
        return np.clip(c, 0, 1)
