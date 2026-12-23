"""Bosque de Oregón al estilo de PlayStation 2: pocos lados, follaje en planos recortados y normales de volumen.
Uso: arboles.py [abetos|pinos|arces|secos|quemados|jovenes|plantas|caido] (sin nombre: todo)."""
import sys, os
sys.path.insert(0, os.path.dirname(__file__))
from taller import *


class Mata:
    """Junta planos de follaje y corteza en una sola malla con normales puestas a mano."""

    def __init__(self):
        self.v, self.f, self.c, self.u, self.n, self.m = [], [], [], [], [], []
        self.mats = []

    def mat(self, nombre):
        if nombre not in self.mats:
            self.mats.append(nombre)
        return self.mats.index(nombre)

    def rejilla(self, P, U, C, N, mat):
        """P[j][i]: puntos; cada celda es un cuadrilátero."""
        b, nj, ni = len(self.v), len(P), len(P[0])
        for j in range(nj):
            for i in range(ni):
                self.v.append(P[j][i]); self.u.append(U[j][i]); self.c.append(C[j][i]); self.n.append(N[j][i])
        k = self.mat(mat)
        for j in range(nj - 1):
            for i in range(ni - 1):
                self.f.append((b + j * ni + i, b + j * ni + i + 1, b + (j + 1) * ni + i + 1, b + (j + 1) * ni + i)); self.m.append(k)

    def tallo(self, puntos, radios, lados, mat, vuelta=1.0, alto=1.6, raices=None, tono=1.0, jag=0.0, rng=None):
        """Tronco o rama: anillos de pocos lados alrededor de una línea."""
        P, U, C, N, largo = [], [], [], [], 0.0
        for j, (p, r) in enumerate(zip(puntos, radios)):
            t = np.asarray(puntos[min(j + 1, len(puntos) - 1)]) - np.asarray(puntos[max(j - 1, 0)])
            t = t / np.linalg.norm(t)
            x = np.cross(t, v(0, 1, 0) if abs(t[1]) < 0.9 else v(1, 0, 0)); x /= np.linalg.norm(x)
            y = np.cross(t, x)
            if j:
                largo += np.linalg.norm(np.asarray(p) - puntos[j - 1])
            fp, fu, fc, fn = [], [], [], []
            for i in range(lados + 1):
                a = 2 * np.pi * (i % lados) / lados
                d = x * np.cos(a) + y * np.sin(a)
                rr = r * (1 + (raices(i % lados, j) if raices else 0))
                q = p + d * rr
                if jag and j == len(puntos) - 1:
                    q = q + t * (np.sin(a * 2 + 1) * 0.6 + np.sin(a * 5) * 0.4) * jag
                fp.append(q); fu.append((i / lados * vuelta, largo / alto)); fn.append(d)
                fc.append(np.ones(3) * tono * (0.55 + 0.45 * min(1, j / 2) if raices else 1.0))
            P.append(fp); U.append(fu); C.append(fc); N.append(fn)
        self.rejilla(P, U, C, N, mat)

    def rama(self, o, rumbo, L, W, sube, cae, mat, eje=None, tono=1.0, tramos=3, ala=0.22, gira=0.0):
        """Plano de follaje doblado a lo largo (dos alas) y curvado por su peso."""
        d = v(np.cos(rumbo), np.sin(rumbo), 0)
        s = v(-d[1], d[0], 0)
        s = s * np.cos(gira) + v(0, 0, 1) * np.sin(gira)
        P, U, C, N = [], [], [], []
        for k in range(tramos + 1):
            q = k / tramos
            p = o + d * L * q * (1 - 0.14 * q) + v(0, 0, L * (sube * q - cae * q * q))
            fp, fu, fc, fn = [], [], [], []
            for sg in (-1, 0, 1):
                w = p + s * sg * W * 0.5 - v(0, 0, abs(sg) * W * ala)
                fuera = w - (eje if eje is not None else o)
                fuera = fuera / (np.linalg.norm(fuera) + 1e-6)
                n = fuera * 0.75 + v(0, 0, 0.65) + s * sg * 0.25
                fp.append(w); fu.append((0.5 + sg * 0.5, q)); fn.append(n / np.linalg.norm(n))
                fc.append(np.ones(3) * tono * (0.55 + 0.45 * q))
            P.append(fp); U.append(fu); C.append(fc); N.append(fn)
        self.rejilla(P, U, C, N, mat)

    def cruz(self, c, ancho, alto, n, mat, giro=0.0, abre=0.0, tono=1.0):
        """Mata baja: planos verticales cruzados, oscuros al pie."""
        for i in range(n):
            a = giro + np.pi * i / n
            d = v(np.cos(a), np.sin(a), 0) * ancho / 2
            f = v(-np.sin(a), np.cos(a), 0) * abre * (1 if i % 2 else -1)
            P = [[c - d, c + d], [c - d * 1.05 + f + v(0, 0, alto), c + d * 1.05 + f + v(0, 0, alto)]]
            U = [[(0, 0), (1, 0)], [(0, 1), (1, 1)]]
            C = [[np.ones(3) * 0.42 * tono] * 2, [np.ones(3) * tono] * 2]
            N = [[v(0, 0, 1)] * 2, [v(0, 0, 1)] * 2]
            self.rejilla(P, U, C, N, mat)

    def objeto(self, nombre):
        ob = malla(nombre, self.v, self.f, None, np.clip(self.c, 0, 1), np.array(self.u), True, [material(m, "#7a705a", 1.0) for m in self.mats], self.m)
        ob.data.normals_split_custom_set_from_vertices([tuple(map(float, n)) for n in self.n])
        return ob


def linea(alto, semilla, inclina, curva, n=8, pie=-0.35):
    """Eje del tronco: casi recto, con una curva leve. Más anillos abajo, donde se mira."""
    rng = np.random.default_rng(semilla)
    a, b = rng.random() * 6.28, rng.random() * 6.28
    def eje(z):
        h = max(z, 0)
        return v(np.cos(a) * inclina * h + curva * np.sin(h / alto * 4 + b) - curva * np.sin(b), np.sin(a) * inclina * h + curva * np.cos(h / alto * 3 + b) - curva * np.cos(b), z)
    zs = [pie, 0.12, 0.55, 1.5] + list(np.linspace(1.5, alto, n)[1:])
    return eje, zs


def raiz(lados, semilla, fuerza):
    rng = np.random.default_rng(semilla + 9)
    peso = [rng.uniform(0.6, 1.2) if i % 2 == 0 else rng.uniform(-0.1, 0.25) for i in range(lados)]
    caida = {0: 1.5, 1: 0.95, 2: 0.30, 3: 0.05}
    return lambda i, j: peso[i] * fuerza * caida.get(j, 0)


def abeto(nombre, r0, alto, desde, n, largo, semilla, inclina=0.01, secas=7, lados=8):
    limpiar()
    rng = np.random.default_rng(semilla)
    m = Mata()
    eje, zs = linea(alto, semilla, inclina, r0 * 0.35)
    radio = lambda z: r0 * (1 - 0.93 * max(0, z / alto) ** 1.05)
    m.tallo([eje(z) for z in zs], [radio(z) for z in zs], lados, "corteza", max(1, round(r0 * 4.6)), 2.6, raiz(lados, semilla, 0.62))
    a = rng.random() * 6.28
    for i in range(n):
        t = ((i + rng.uniform(-0.6, 0.6)) / n)
        t = min(0.985, max(0, t)) ** 0.92
        z = desde + (alto - desde - 0.25) * t
        a += 2.399 + rng.normal() * 0.55
        forma = (1 - t) ** 0.78 * (0.62 + 0.38 * min(1, t * 6)) + 0.05      # copa: angosta abajo, ancha y luego punta
        L = largo * forma * rng.choice([1.0, 1.0, 0.72, 1.22, 0.5]) * rng.uniform(0.86, 1.12)
        L = max(L, 0.55)
        e = eje(z)
        sube = 0.42 * t - 0.02 + rng.normal() * 0.08
        cae = (0.62 - 0.35 * t) * rng.uniform(0.75, 1.35)
        d = v(np.cos(a), np.sin(a), 0)
        m.rama(e + d * radio(z) * 0.5, a, L, L * rng.uniform(0.62, 0.80), sube, cae, "rama_abeto", eje(z - L * 0.35), rng.uniform(0.72, 1.05) * (0.78 + 0.30 * t), 3 if L > 1.6 else 2, 0.20, rng.normal() * 0.22)
    m.rama(eje(alto - 0.9), rng.random() * 6, 1.3, 0.8, 1.0, 0.0, "rama_abeto", eje(alto - 1), 1.0, 2, 0.1)
    for i in range(secas):
        z = rng.uniform(min(2.1, desde * 0.5), desde * 1.05)
        b = rng.random() * 6.28
        L = rng.uniform(0.7, 2.1) * (0.7 + r0 * 0.6)
        d = v(np.cos(b), np.sin(b), 0)
        m.rama(eje(z) + d * radio(z) * 0.8, b, L, L * 0.5, rng.uniform(-0.15, 0.15), rng.uniform(0.05, 0.3), "rama_seca", eje(z - 1), 0.8, 2, rng.uniform(-0.1, 0.1), rng.uniform(-0.9, 0.9))
    m.objeto("arbol")
    exportar(nombre)
    vista_previa(nombre, ((20, 5),), tam=420, muestras=6)


def pino(nombre, r0, alto, desde, n, largo, semilla):
    limpiar()
    rng = np.random.default_rng(semilla)
    m = Mata()
    eje, zs = linea(alto, semilla, 0.03, 0.28)
    radio = lambda z: r0 * (1 - 0.80 * max(0, z / alto))
    m.tallo([eje(z) for z in zs], [radio(z) for z in zs], 7, "corteza_pino", max(1, round(r0 * 5)), 2.4, raiz(7, semilla, 0.32))
    a = 0
    for i in range(n):
        t = (i + rng.random()) / n
        z = desde + (alto - desde) * t ** 0.85
        a += 2.2 + rng.normal() * 0.8
        L = largo * (0.55 + 0.6 * np.sin(np.pi * min(1, 0.25 + t * 0.75))) * rng.uniform(0.6, 1.2)
        d = v(np.cos(a), np.sin(a), 0)
        m.rama(eje(z) + d * radio(z) * 0.4, a, L, L * 0.85, rng.uniform(0.15, 0.55), rng.uniform(0.0, 0.35), "rama_pino", eje(z - L * 0.6), rng.uniform(0.75, 1.1), 2, 0.12, rng.normal() * 0.35)
    for i in range(6):
        z, b = rng.uniform(1.8, desde), rng.random() * 6.28
        L = rng.uniform(0.5, 1.2)
        m.rama(eje(z) + v(np.cos(b), np.sin(b), 0) * radio(z) * 0.8, b, L, L * 0.5, rng.uniform(-0.1, 0.3), 0.2, "rama_seca", eje(z - 1), 0.85, 1, 0.0, rng.uniform(-0.8, 0.8))
    m.objeto("arbol")
    exportar(nombre)
    vista_previa(nombre, ((20, 5),), tam=420, muestras=6)


def joven(nombre, r0, alto, n, largo, semilla):
    limpiar()
    rng = np.random.default_rng(semilla)
    m = Mata()
    m.tallo([v(0, 0, -0.15), v(0.02, 0.01, alto * 0.5), v(0, 0, alto * 0.97)], [r0, r0 * 0.6, r0 * 0.1], 5, "corteza", 1, 1.6)
    a = 0
    for i in range(n):
        t = (i + rng.random() * 0.8) / n
        z = 0.10 + (alto - 0.35) * t
        a += 2.399 + rng.normal() * 0.4
        L = largo * (1 - t) ** 0.85 * rng.uniform(0.72, 1.18) + 0.14
        m.rama(v(0, 0, z), a, L, L * 0.78, 0.25 + 0.25 * t, rng.uniform(0.25, 0.55), "rama_abeto", v(0, 0, z - L * 0.4), rng.uniform(0.85, 1.15), 2, 0.18, rng.normal() * 0.15)
    m.rama(v(0, 0, alto - 0.35), 1.0, 0.42, 0.26, 1.0, 0.0, "rama_abeto", None, 1.1, 1, 0.05)
    m.objeto("arbol")
    exportar(nombre)
    vista_previa(nombre, ((20, 5),), tam=420, muestras=6)


def arce(nombre, alto, tallos, semilla):
    limpiar()
    rng = np.random.default_rng(semilla)
    m = Mata()
    for k in range(tallos):
        a = 6.28 * k / tallos + rng.normal() * 0.4
        d = v(np.cos(a), np.sin(a), 0)
        h, abre = alto * rng.uniform(0.7, 1.0), rng.uniform(0.25, 0.55)
        pts = [d * 0.08 + v(0, 0, -0.2)] + [d * (0.08 + abre * h * q ** 1.4) + v(rng.normal() * 0.09, rng.normal() * 0.09, h * q * (1 - 0.18 * q)) for q in (0.3, 0.6, 1.0)]
        r = rng.uniform(0.045, 0.075)
        m.tallo(pts, [r * 1.3, r, r * 0.7, r * 0.25], 5, "corteza_arce", 1, 1.4)
        for q in range(8):
            f = rng.uniform(0.35, 1.0) * 3
            j = min(2, int(f))
            p = pts[j] + (pts[j + 1] - pts[j]) * (f - j)
            b = a + rng.normal() * 1.3
            L = rng.uniform(0.75, 1.5) * alto / 4.5
            m.rama(p, b, L, L * 0.95, rng.uniform(-0.05, 0.45), rng.uniform(0.15, 0.5), "rama_arce", v(0, 0, h * 0.3), rng.uniform(0.75, 1.15), 2, 0.10, rng.normal() * 0.35)
    m.objeto("arbol")
    exportar(nombre)
    vista_previa(nombre, ((20, 5),), tam=420, muestras=6)


def seco(nombre, r0, alto, semilla):
    limpiar()
    rng = np.random.default_rng(semilla)
    m = Mata()
    eje, zs = linea(alto, semilla, 0.02, 0.10, 5)
    radio = lambda z: r0 * (1 - 0.42 * max(0, z / alto))
    m.tallo([eje(z) for z in zs], [radio(z) for z in zs], 7, "corteza_seca", 2, 2.8, raiz(7, semilla, 0.45), 1.0, 0.7)
    m.tallo([eje(alto - 1.6), eje(alto - 0.5)], [radio(alto) * 0.9, 0.01], 5, "corteza_seca", 1, 1.0, tono=0.4)
    for i in range(12):
        z, b = rng.uniform(1.6, alto * 0.95), rng.random() * 6.28
        L = rng.uniform(0.8, 2.6)
        m.rama(eje(z) + v(np.cos(b), np.sin(b), 0) * radio(z) * 0.85, b, L, L * 0.5, rng.uniform(-0.05, 0.35), rng.uniform(0.0, 0.3), "rama_seca", eje(z - 1), 1.0, 2, 0.0, rng.uniform(-0.9, 0.9))
    m.objeto("arbol")
    exportar(nombre)
    vista_previa(nombre, ((20, 5),), tam=420, muestras=6)


def quemado(nombre, r0, alto, semilla, ramas=4):
    """Lo que deja un incendio: el tronco negro, partido arriba, con muñones."""
    limpiar()
    rng = np.random.default_rng(semilla)
    m = Mata()
    eje, zs = linea(alto, semilla, 0.03, r0 * 0.5, 6)
    radio = lambda z: r0 * (1 - 0.62 * max(0, z / alto))
    m.tallo([eje(z) for z in zs], [radio(z) for z in zs], 7, "corteza_quemada", max(1, round(r0 * 5)), 2.2, raiz(7, semilla, 0.55), jag=r0 * 2.2, rng=rng)
    for i in range(ramas):
        z = alto * rng.uniform(0.35, 0.92)
        a, L = rng.random() * 6.28, rng.uniform(0.35, 1.25)
        d = v(np.cos(a), np.sin(a), rng.uniform(-0.25, 0.35))
        o = eje(z) + d * radio(z) * 0.6
        m.tallo([o, o + d * L * 0.6, o + d * L + v(0, 0, rng.uniform(-0.2, 0.15))], [0.055, 0.035, 0.010], 4, "corteza_quemada", 1, 1.2, tono=0.8)
    m.objeto(nombre)
    exportar(nombre)
    vista_previa(nombre, ((0, 5),), muestras=6)


def roca(nombre, rx, ry, rz, semilla, trama=0.8, tosca=0.0):
    """Piedra facetada: una esfera de pocas caras, golpeada con planos."""
    import bmesh
    rng = np.random.default_rng(semilla)
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=2, radius=1.0)
    bm.verts.ensure_lookup_table(); bm.verts.index_update()
    P = np.array([list(p.co) for p in bm.verts])
    for _ in range(9 if not tosca else 13):
        n = rng.normal(size=3); n /= np.linalg.norm(n)
        d = P @ n - rng.uniform(0.62, 0.9)
        P -= np.outer(np.maximum(d, 0) * 0.92, n)
    if tosca:                         # que no parezca un balón
        P += tosca * rng.uniform(-1, 1, P.shape)
    P = P * (rx, ry, rz) + (0, 0, rz * 0.35)
    F = [tuple(q.index for q in f.verts) for f in bm.faces]
    bm.free()
    vs, fs, us, cs = [], [], [], []
    for f in F:                       # caras sueltas: UV por el eje dominante, aristas a la vista
        a = P[list(f)]
        n = np.abs(np.cross(a[1] - a[0], a[2] - a[0])); e = int(n.argmax())
        ejes = [(1, 2), (0, 2), (0, 1)][e]
        b = len(vs)
        for q in a:
            vs.append(q); us.append((q[ejes[0]] / trama, q[ejes[1]] / trama)); cs.append(np.ones(3) * (0.55 + 0.45 * np.clip(q[2] / rz, 0, 1)))
        fs.append((b, b + 1, b + 2))
    ob = malla(nombre, vs, fs, material("piedra", "#77736a", 0.95), np.array(cs), np.array(us), False)
    return ob


def plantas():
    limpiar()
    rng = np.random.default_rng(2)
    # helecho espada: once frondas en arco
    for k, (n, l0, l1) in enumerate(((11, 0.55, 0.95), (8, 0.45, 0.70))):
        m = Mata()
        for i in range(n):
            a = i * 2.399 + rng.normal() * 0.25
            L, W = rng.uniform(l0, l1), 0.17 * (1 if k == 0 else 0.85)
            d, s = v(np.cos(a), np.sin(a), 0), v(-np.sin(a), np.cos(a), 0)
            ang, p = rng.uniform(0.75, 1.25), d * 0.02
            P, U, C, N = [], [], [], []
            for j in range(5):
                q = j / 4
                P.append([p + s * sg * W * 0.5 - v(0, 0, abs(sg) * 0.022) for sg in (-1, 0, 1)])
                U.append([(0.5 + sg * 0.5, q) for sg in (-1, 0, 1)])
                C.append([np.ones(3) * (0.38 + 0.66 * q)] * 3)
                n_ = v(0, 0, 0.8) + d * 0.4
                N.append([(n_ + s * sg * 0.3) / np.linalg.norm(n_ + s * sg * 0.3) for sg in (-1, 0, 1)])
                p = p + (d * np.cos(ang) + v(0, 0, np.sin(ang))) * L / 4
                ang -= 0.46 + 0.16 * q
            m.rejilla(P, U, C, N, "helecho")
        m.objeto("helecho" if k == 0 else "helecho_b")
    for nombre, ancho, alto, n, mat, abre in (("pasto", 0.44, 0.34, 3, "pasto", 0.05), ("pasto_seco", 0.60, 0.52, 3, "pasto_seco", 0.07), ("junco", 0.56, 0.95, 3, "junco", 0.05),
                                              ("arandano", 1.05, 0.95, 4, "arandano", 0.08), ("arandano_b", 0.70, 0.58, 3, "arandano", 0.05)):
        m = Mata(); m.cruz(v(0, 0, -0.03), ancho, alto, n, mat, 0.3, abre); m.objeto(nombre)
    m = Mata()          # mancha de hojarasca: se adapta poco, por eso va apenas alzada
    P = [[v(x, y, 0.012 + 0.012 * np.sin(x * 5 + y * 3)) for x in (-0.5, 0, 0.5)] for y in (-0.5, 0, 0.5)]
    m.rejilla(P, [[(x[0] + 0.5, x[1] + 0.5) for x in f] for f in P], [[np.ones(3)] * 3] * 3, [[v(0, 0, 1)] * 3] * 3, "hojarasca")
    m.objeto("hojarasca")
    for h in range(4):         # hojas sueltas
        u0, v0 = (h % 2) * 0.5, 0.5 - (h // 2) * 0.5
        P = [[v(x * 0.13, y * 0.13, 0.055 * (x * x + y * y) * (1 if h % 2 else -0.6) + 0.02 * x * y + 0.004) for x in (-0.5, 0, 0.5)] for y in (-0.5, 0, 0.5)]
        m = Mata()
        m.rejilla(P, [[(u0 + (x + 0.5) * 0.5, v0 + (y + 0.5) * 0.5) for x in (-0.5, 0, 0.5)] for y in (-0.5, 0, 0.5)], [[np.ones(3)] * 3] * 3, [[v(0, 0, 1)] * 3] * 3, "hojas")
        m.objeto(f"hoja_{h}")
    for i, (rx, ry, rz) in enumerate(((0.30, 0.24, 0.17), (0.17, 0.14, 0.11), (0.55, 0.42, 0.34), (0.95, 0.75, 0.62))):
        roca(f"piedra_{i}", rx, ry, rz, i + 4)
    for k, L in enumerate((1.1, 1.8)):      # ramas caídas
        m = Mata()
        pts = [v(-L / 2, 0, 0.02), v(-L * 0.1, 0.10 * L, 0.06), v(L * 0.25, 0.04 * L, 0.05), v(L / 2, -0.10 * L, 0.03)]
        m.tallo(pts, [0.035, 0.03, 0.022, 0.008], 5, "corteza_seca", 1, 1.0, tono=0.75)
        for q, a, l in ((1, 1.1, 0.45), (2, -0.9, 0.5)):
            m.rama(pts[q], a, L * l, L * l * 0.5, 0.12, 0.15, "rama_seca", pts[q] - v(0, 0, 1), 0.8, 1, 0.0)
        m.objeto(f"rama_{k}")
    p = Pieza()                # agujas para apartar con la mano
    for i in range(16):
        a, x, y = rng.random() * 6.28, *(rng.normal(size=2) * 0.03)
        l = rng.uniform(0.018, 0.038)
        d = v(np.cos(a), np.sin(a), rng.uniform(-0.1, 0.25)) * l
        o = v(x, y, 0.006 + rng.random() * 0.012)
        p.tubo([o - d, o + d], 0.0008, ["#8a6234", "#a57a42", "#6d4a28", "#59401f"][i % 4], 3)
    p.objeto("agujas", "agujas", 1.0)
    p = Pieza()                # tocón (misma altura que antes: las escenas suben por él)
    p.torno([(0.40, -0.1, "#5a4634"), (0.28, 0.08, "#7a644c"), (0.235, 0.40, "#7a644c"), (0.23, 0.44, "#8a6e4e")], "#7a644c", 9, ruido=0.06, uv=(2, 0.3))
    p.objeto("tocon", "corteza", 1.0, suave=True)
    q = Pieza()
    q.torno([(0.23, 0.44, "#7a5a3a"), (0.12, 0.452, "#b08a56"), (0.0001, 0.448, "#8a6538")], "#a07c4c", 9, ruido=0.06)
    ob = q.objeto("corte", "madera_rota", 1.0)
    import bpy
    bpy.ops.object.select_all(action="DESELECT")
    a = bpy.data.objects["tocon"]; ob.select_set(True); a.select_set(True)
    bpy.context.view_layer.objects.active = a
    bpy.ops.object.join()
    exportar("plantas")


def caido():
    limpiar()
    rng = np.random.default_rng(3)
    vs, fs, cs, uvs = [], [], [], []
    N, L, largo, R = 14, 13, 7.0, 0.52
    for j in range(N + 1):
        x = (j / N - 0.5) * largo
        r = R * (1 - 0.16 * j / N)
        for i in range(L):
            a = 2 * np.pi * (i % (L - 1)) / (L - 1)
            rug = 0.05 * np.sin(a * 9 + np.sin(x * 1.3) * 1.4) + 0.03 * np.sin(a * 16 + np.sin(x * 0.9 + 2) * 2)
            rr = r * (1 + rug)
            jag = (rng.uniform(-0.16, 0.16) if j in (0, N) else 0)
            vs.append((x + jag, np.cos(a) * rr, R * 0.86 + np.sin(a) * rr + 0.05 * np.sin(x * 0.7)))
            cs.append(np.ones(3) * (0.62 + 0.38 * (0.5 + 0.5 * np.sin(a))) * (1 + 1.5 * min(0, rug)))
            uvs.append((i / (L - 1) * 4, x / 1.6))
    for j in range(N):
        for i in range(L - 1):
            fs.append((j * L + i + 1, (j + 1) * L + i + 1, (j + 1) * L + i, j * L + i))
    malla("tronco", vs, fs, material("corteza_musgo", "#7a6a4a", 1.0), np.clip(cs, 0, 1), np.array([(b, a) for a, b in uvs]))
    p = Pieza()
    for x, s in ((-largo / 2 + 0.03, -1), (largo / 2 - 0.03, 1)):
        r = R * (1 if s < 0 else 0.84)
        prof = [(0.0001, 0.02, "#6b4a2c"), (r * 0.3, 0.05, "#8a6238"), (r * 0.6, 0.0, "#7a5430"), (r * 0.98, -0.04, "#4a3522")]
        p.torno(prof[::-1] if s < 0 else prof[::-1], "#7a5430", 26, (x, 0, R * 0.86 + 0.05 * np.sin(x * 0.7)), (s, 0, 0), 0.05)
    for x, a, l in ((-1.7, 0.5, 0.42), (0.9, -0.35, 0.3), (2.3, 0.9, 0.5)):
        d = v(0.25, np.sin(a), np.cos(a))
        o = v(x, 0, R * 0.86)
        p.tubo([o + d * R * 0.8, o + d * (R + l * 0.6), o + d * (R + l) + v(0.05, 0, 0)], 0.062, "#5a4632", 8, 0.04)
    p.objeto("cortes", "madera_rota", 1.0, suave=True)
    exportar("tronco_caido")
    vista_previa("tronco_caido", ((20, 25),), muestras=6)


TODO = {
    "caido": caido,
    "abetos": lambda: [abeto("abeto_1", 0.52, 25.0, 6.2, 74, 3.9, 11), abeto("abeto_2", 0.40, 21.0, 4.6, 66, 3.2, 12, 0.02), abeto("abeto_3", 0.68, 29.0, 8.4, 80, 4.6, 13, -0.01, 9), abeto("abeto_4", 0.17, 9.5, 1.7, 46, 1.9, 14, 0.03, 4, 6)],
    "pinos": lambda: [pino("pino_1", 0.24, 16.0, 8.0, 22, 2.7, 21), pino("pino_2", 0.30, 19.5, 10.5, 26, 3.1, 22)],
    "jovenes": lambda: [joven("joven_1", 0.03, 1.5, 22, 0.75, 31), joven("joven_2", 0.05, 3.1, 34, 1.15, 32)],
    "arces": lambda: [arce("arce_1", 3.9, 4, 41), arce("arce_2", 5.0, 5, 42)],
    "secos": lambda: [seco("seco_1", 0.30, 7.5, 51), seco("seco_2", 0.42, 12.0, 52)],
    "quemados": lambda: [quemado("quemado_1", 0.30, 7.0, 61, 5), quemado("quemado_2", 0.42, 11.5, 62, 7), quemado("quemado_3", 0.24, 3.4, 63, 2)],
    "plantas": plantas,
}

if __name__ == "__main__":
    for q in [a for a in sys.argv[1:] if a in TODO] or TODO:
        TODO[q]()
