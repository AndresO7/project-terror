"""Cabezas: geometría con SDF y rasgos dibujados en una textura cilíndrica (ojeras, cejas,
pestañas, arrugas). Marco local: x derecha, y hacia la cara, z arriba, origen entre las orejas."""
import os
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from hornear import hornear, de_campo
from sdf import Campo, v, unit, ruido3
from comun import *

TEX = os.path.join(RAIZ, "vistas", "texturas")
AN, AL = 1024, 512
OJO = v(0.0325, 0.0745, 0.008)

EXPRESION = {   # apertura del ojo, ceja (sube, enojo), comisura, boca abierta
    "dormida": (0.0, 0.000, 0.000, 0.0010, 0.0),
    "neutra": (0.0050, 0.000, 0.000, 0.0000, 0.0),
    "susto": (0.0108, 0.008, -0.006, -0.0048, 0.009),
    "sonrisa": (0.0030, 0.001, -0.001, 0.0065, 0.0),
    "seria": (0.0042, -0.002, 0.003, -0.0025, 0.0),
}


BOSTEZO = {}        # expresión -> cuánto cae la mandíbula (0 a 1): un bostezo que no para donde debería


class Cara:
    def __init__(self, piel="#c99a78", ancho=1.0, papada=0.0, nariz=1.0, edad=0.5, ceja="#4a3a2c",
                 barba=None, barba_larga=0.0, bigote=None, orejas=1.0, rubor=0.35, menton=1.0, ojeras=0.6):
        self.__dict__.update(locals())


def uv_cil(p):
    s = np.arctan2(p[:, 0], p[:, 1] + 0.02)
    return np.stack([0.5 + s / (2 * np.pi), np.clip((p[:, 2] + 0.18) / 0.34, 0, 1)], 1)


def _px(p):
    u = uv_cil(np.atleast_2d(np.asarray(p, float)))
    return [(a * AN, (1 - b) * AL) for a, b in u]


def textura(nombre, k, expr, semilla=1):
    ap, cs, ce, com, ab = EXPRESION[expr]
    rng = np.random.default_rng(semilla)
    base_ = np.array([int(k.piel[i:i + 2], 16) for i in (1, 3, 5)], float)
    yy, xx = np.mgrid[0:AL, 0:AN]
    P = np.stack([np.cos(xx / AN * 2 * np.pi), np.sin(xx / AN * 2 * np.pi), yy / AL * 2.2], -1)
    m = ruido3(P, 0.35, semilla, 3)[..., None]
    a = base_ * (1 + 0.06 * m)
    im = Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))

    def capa(fn, color, alfa, borroso):
        nonlocal im
        c = Image.new("L", (AN * 2, AL * 2), 0)
        fn(ImageDraw.Draw(c))
        c = c.resize((AN, AL), Image.LANCZOS)
        if borroso:
            c = c.filter(ImageFilter.GaussianBlur(borroso))
        c = c.point(lambda q: int(q * alfa))
        im = Image.composite(Image.new("RGB", (AN, AL), color), im, c)

    def E2(pts):
        return [(x * 2, y * 2) for x, y in _px(pts)]

    def elip(dr, c, rx, rz):
        (x, y), = E2([c])
        ex = rx / (2 * np.pi * 0.10) * AN * 2
        ez = rz / 0.34 * AL * 2
        dr.ellipse((x - ex, y - ez, x + ex, y + ez), fill=255)

    osc = tuple(int(q * 0.45) for q in base_)
    for sg in (-1, 1):
        capa(lambda d: elip(d, (sg * 0.043, 0.075, -0.024), 0.020, 0.016), "#a8492f", k.rubor, 9)
        capa(lambda d: elip(d, (sg * 0.033, 0.088, -0.009), 0.019, 0.0085), "#6e4a46", k.ojeras * 0.8, 5)
        capa(lambda d: elip(d, (sg * 0.031, 0.088, 0.012), 0.020, 0.011), "#6b4038", 0.35, 6)
    capa(lambda d: elip(d, (0, 0.11, -0.022), 0.013, 0.012), "#a8492f", k.rubor * 1.1, 6)

    # ceja: muchos trazos cortos
    def cejas(d):
        for sg in (-1, 1):
            for t in np.linspace(0, 1, 46):
                x = 0.012 + 0.042 * t
                z = 0.0275 + cs + 0.0075 * np.sin(t * 2.6) - ce * (1 - t) * 2 + rng.normal() * 0.0012
                L = 0.0055 * (1 - 0.4 * t)
                a, b = (sg * x, 0.092 - 0.35 * x, z), (sg * (x + 0.0045), 0.092 - 0.35 * x, z + L * (0.8 - t))
                d.line(E2([a, b]), fill=255, width=5)
    capa(cejas, k.ceja, 0.85, 0.6)

    # línea de pestañas
    def pest(d):
        for sg in (-1, 1):
            pts = []
            for t in np.linspace(-1, 1, 17):
                x = OJO[0] + 0.0155 * t
                z = OJO[2] - (0.0045 if ap == 0 else -ap * 0.95) * (1 - t * t) - (0.0012 if ap == 0 else 0) - 0.001 * abs(t)
                pts.append((sg * x, OJO[1] + 0.0165 * np.sqrt(max(0.02, 1 - 0.75 * t * t)), z))
            q = E2(pts)
            d.line(q, fill=255, width=9 if ap == 0 else 7, joint="curve")
            if ap == 0:
                for i in range(3, 17, 2):
                    d.line([q[i], (q[i][0] + sg * (i - 8) * 1.2, q[i][1] + 13)], fill=255, width=4)
    capa(pest, "#1d1512", 0.95, 0.5)

    # arrugas finas dibujadas a pluma
    def arrugas(d):
        for sg in (-1, 1):
            d.line(E2([(sg * (0.019 + 0.016 * t), 0.100 - 0.012 * t, -0.026 - 0.036 * t + com * t) for t in np.linspace(0, 1, 9)]),
                   fill=255, width=5, joint="curve")
            for j in range(3):
                z = OJO[2] - 0.004 + j * 0.005
                d.line(E2([(sg * (0.053 + 0.012 * t), 0.066 - 0.012 * t, z + (j - 1) * 0.004 * t) for t in np.linspace(0, 1, 5)]), fill=200, width=4)
            d.line(E2([(sg * (0.018 + 0.026 * t), 0.092 - 0.012 * t, -0.0105 - 0.005 * np.sin(t * 3.1)) for t in np.linspace(0, 1, 9)]), fill=230, width=4)
        for j in range(3):
            z = 0.047 + j * 0.0105 + cs * 0.4
            d.line(E2([(x, 0.095 - 2 * x * x, z + 0.0022 * np.sin(x * 160 + j)) for x in np.linspace(-0.036, 0.036, 15)]), fill=150 if cs <= 0.001 else 255, width=4)
    capa(arrugas, osc, 0.25 + 0.55 * k.edad, 0.7)

    # boca
    def labios(d):
        pts = [(x, 0.1, -0.0535 + com * (abs(x) / 0.026) ** 2 + 0.0045 * np.cos(x * 60)) for x in np.linspace(-0.025, 0.025, 15)]
        pts += [(x, 0.1, -0.0680 - ab * 0.7 + com * (abs(x) / 0.026) ** 2 + 0.004 * (abs(x) / 0.025) ** 2) for x in np.linspace(0.025, -0.025, 15)]
        d.polygon(E2(pts), fill=255)
    capa(labios, "#8c4a3c", 0.55, 2)

    def linea_boca(d):
        pts = [(x, 0.1, -0.0598 - ab * 0.3 + com * (abs(x) / 0.026) ** 2 - 0.0008 * np.cos(x * 200)) for x in np.linspace(-0.027, 0.027, 21)]
        d.line(E2(pts), fill=255, width=7, joint="curve")
        if BOSTEZO.get(expr):
            for q in np.linspace(0.6, 1, 4):
                elip(d, (0, 0.1, -0.0605 - 0.032 * BOSTEZO[expr]), 0.0225 * q, (0.006 + 0.036 * BOSTEZO[expr]) * q)
        elif ab:
            elip(d, (0, 0.1, -0.0608 - ab * 0.4), 0.014, ab * 0.9)
    capa(linea_boca, "#2a1512", 0.9, 0.6)

    if k.barba:
        def bar(d):
            d.polygon(E2([(x, 0.1 - abs(x) * 0.5, -0.040 - 0.004 * np.cos(x * 90) + (abs(x) / 0.07) ** 3 * 0.055) for x in np.linspace(-0.075, 0.075, 25)]
                         + [(0.075, 0.03, -0.15), (-0.075, 0.03, -0.15)]), fill=255)
        capa(bar, k.barba, 0.55, 5)
        capa(labios, "#8c4a3c", 0.45, 2)
        capa(linea_boca, "#2a1512", 0.8, 0.6)
    os.makedirs(TEX, exist_ok=True)
    ruta = os.path.join(TEX, nombre + ".png")
    im.save(ruta)
    return ruta


def mat_cara(nombre, ruta):
    m = material(nombre, "#ffffff", 0.8)
    t = m.node_tree.nodes.new("ShaderNodeTexImage")
    t.image = bpy.data.images.load(ruta)
    t.image.pack()
    m.node_tree.links.new(t.outputs["Color"], m.node_tree.nodes["Principled BSDF"].inputs["Base Color"])
    return m


def cara(nombre, k, expr="neutra", semilla=1, triangulos=9000, paso=0.0026):
    """Devuelve [malla de la cara, ojos]. Un material con textura por expresión."""
    ap, cs, ce, com, ab = EXPRESION[expr]
    bz = BOSTEZO.get(expr, 0.0)
    A = k.ancho
    c = Campo(paso, k=0.022)
    c.elipsoide(v(0, -0.014, 0.045), v(0.077 * (0.6 + 0.4 * A), 0.094, 0.084))
    c.elipsoide(v(0, 0.020, -0.022), v(0.066 * A, 0.070, 0.086), k=0.03)
    for sg in (-1, 1):
        c.elipsoide(v(sg * 0.046 * A, 0.008, -0.066), v(0.026, 0.034, 0.030), k=0.03)
        c.elipsoide(v(sg * 0.043 * A, 0.056, -0.030), v(0.026 * A, 0.026, 0.026), k=0.022)
        c.capsula(v(sg * 0.010, 0.089, 0.0285 + cs * 0.6), v(sg * 0.052, 0.070, 0.031 + cs * 0.6), 0.0085, 0.0095, k=0.018)
        c.elipsoide(v(sg * 0.0785 * (0.6 + 0.4 * A), -0.006, -0.002), v(0.010, 0.020, 0.032) * k.orejas, k=0.008)
        c.elipsoide(v(sg * 0.0865 * (0.6 + 0.4 * A), -0.002, 0.002), v(0.006, 0.010, 0.018) * k.orejas, k=0.004, modo="resta")
    c.elipsoide(v(0, 0.062 - 0.008 * bz, -0.098 - 0.060 * bz), v(0.029 * A, 0.023, 0.020) * k.menton, k=0.026)
    if bz:
        for sg in (-1, 1):      # las mejillas estiradas hasta el mentón
            c.capsula(v(sg * 0.046 * A, 0.036, -0.035), v(sg * 0.022 * A, 0.052, -0.098 - 0.056 * bz), 0.021, 0.016, k=0.03)
    if k.papada:
        c.elipsoide(v(0, 0.030, -0.112), v(0.048 * A, 0.044, 0.024) * (0.8 + k.papada * 0.4), k=0.03)
    # cuencas, nariz, boca
    for sg in (-1, 1):
        c.elipsoide(v(sg * OJO[0], 0.099, 0.009), v(0.020, 0.017, 0.0125), k=0.014, modo="resta", color=None)
    n = k.nariz
    c.capsula(v(0, 0.088, 0.016), v(0, 0.106 + 0.004 * n, -0.020), 0.0085, 0.0125 * n, k=0.012)
    for sg in (-1, 1):
        c.elipsoide(v(sg * 0.0125 * n, 0.098, -0.0245), v(0.0085, 0.0105, 0.0075) * n, k=0.006)
        c.elipsoide(v(sg * 0.0065 * n, 0.106, -0.0335), v(0.0034, 0.005, 0.004) * n, k=0.002, modo="resta", color=None)
    c.elipsoide(v(0, 0.080, -0.058), v(0.034, 0.018, 0.022), k=0.014)
    c.capsula(v(-0.017, 0.0915, -0.0555 + com * 0.4), v(0.017, 0.0915, -0.0555 + com * 0.4), 0.0048, k=0.006)
    c.capsula(v(-0.013, 0.0905 - 0.012 * bz, -0.0660 - ab * 0.7 + com * 0.2 - 0.066 * bz), v(0.013, 0.0905 - 0.012 * bz, -0.0660 - ab * 0.7 + com * 0.2 - 0.066 * bz), 0.0056, k=0.006)
    for sg in (-1, 1):
        c.elipsoide(v(sg * 0.027, 0.083, -0.0605 + com), v(0.004, 0.006, 0.003), k=0.004, modo="resta", color=None)
    c.capsula(v(-0.022, 0.0985, -0.0605 - ab * 0.3 + com * 0.3), v(0.022, 0.0985, -0.0605 - ab * 0.3 + com * 0.3), 0.0016 + ab * 0.5, k=0.003, modo="resta", color=None)
    if bz:
        c.elipsoide(v(0, 0.094, -0.0605 - 0.032 * bz), v(0.0205, 0.062, 0.006 + 0.034 * bz), k=0.006, modo="resta", color=None)
    # párpados
    for sg in (-1, 1):
        o = v(sg * OJO[0], OJO[1], OJO[2])
        c.elipsoide(o, v(0.0178, 0.0172, 0.0168), k=0.004)
        if ap > 0:
            c.elipsoide(o + v(0, 0.013, -0.0005), v(0.0138, 0.016, ap), k=0.0015, modo="resta", color=None)
        c.capsula(o + v(-0.012, 0.0105, -0.0125), o + v(0.012, 0.0095, -0.0125), 0.0045, k=0.006)
    # cuello
    c.capsula(v(0, -0.012, -0.06), v(0, -0.030, -0.175), 0.050 * (0.5 + 0.5 * A), 0.054 * (0.5 + 0.5 * A), k=0.03)
    if k.barba and k.barba_larga:
        c.elipsoide(v(0, 0.058, -0.105), v(0.050 * A, 0.036, 0.030 + 0.030 * k.barba_larga), k=0.02)
    mat = mat_cara("cara_" + nombre, textura(nombre, k, expr, semilla))
    vv, ff = c.malla()
    ob = malla("cara_" + expr, vv, ff, mat)
    aplicar(ob, "SMOOTH", factor=0.4, iterations=1)
    # más triángulos en la cara que en la nuca: se decima cada mitad por su lado
    g_ = ob.vertex_groups.new(name="nuca")
    p, no = leer(ob)
    for i in np.nonzero((p[:, 1] < 0.03) | (p[:, 2] < -0.125) | (p[:, 2] > 0.075))[0]:
        g_.add([int(i)], 1.0, "REPLACE")
    aplicar(ob, "DECIMATE", ratio=min(1, triangulos * 1.25 / len(ff)), vertex_group="nuca", vertex_group_factor=1.0)
    if len(ob.data.polygons) > triangulos:
        aplicar(ob, "DECIMATE", ratio=triangulos / len(ob.data.polygons))
    p, no = leer(ob)
    me = ob.data
    uv = me.uv_layers.new(name="UVMap")
    li = np.empty(len(me.loops), np.int32)
    me.loops.foreach_get("vertex_index", li)
    uvs = uv_cil(p)[li].reshape(-1, 3, 2)
    salto = np.ptp(uvs[..., 0], axis=1) > 0.5           # costura de la nuca
    uvs[salto, :, 0] = np.where(uvs[salto, :, 0] < 0.5, uvs[salto, :, 0] + 1, uvs[salto, :, 0])
    uv.data.foreach_set("uv", uvs.reshape(-1).astype(np.float32))
    me.polygons.foreach_set("use_smooth", np.ones(len(me.polygons), dtype=bool))
    lam = np.array(Image.open(os.path.join(TEX, nombre + ".png")).convert("RGB"), float) / 255
    lam = np.where(lam <= 0.04045, lam / 12.92, ((lam + 0.055) / 1.055) ** 2.4)
    def piel(q, n_):
        u = uv_cil(q)
        return lam[np.clip(((1 - u[:, 1]) * AL).astype(int), 0, AL - 1), (u[:, 0] * AN).astype(int) % AN]
    hornear(ob, c, 256, "cara-" + nombre, "piel", piel, 0.75, luz=0.7, gasto=0.02, colores=80, uv_listo=True)
    objs = [ob]
    if ap > 0:
        objs.append(ojos("ojos_" + expr, abajo=0.10 if expr != "susto" else 0.0, **k.__dict__.get("ojos", {})))
    return objs


def ojos(nombre, iris="#4a3320", abajo=0.1, r=0.0160, vacios=False):
    vs, fs, cs = [], [], []
    for sg in (-1, 1):
        g = unit(v(-sg * 0.03, 1, -abajo))
        L, U = unit(np.cross(g, v(0, 0, 1))), None
        U = np.cross(L, g)
        b0 = len(vs)
        anillos = [0, 13, 14, 29, 33, 60, 100, 180]
        cols = ["#0d0a09", "#0d0a09", iris, iris, "#241812", "#b5a894", "#8a7a66", "#6a5a4a"]
        if vacios:
            cols = ["#060505"] * 8
        N = 8
        for a, cc in zip(anillos, cols):
            for i in range(N):
                t = 2 * np.pi * i / N
                d = g * np.cos(np.radians(a)) + (L * np.cos(t) + U * np.sin(t)) * np.sin(np.radians(a))
                vs.append(v(sg * OJO[0], OJO[1], OJO[2]) + d * r)
                cs.append(srgb(cc))
        for j in range(len(anillos) - 1):
            for i in range(N):
                k = (i + 1) % N
                fs.append((b0 + j * N + k, b0 + (j + 1) * N + k, b0 + (j + 1) * N + i, b0 + j * N + i))
    return malla(nombre, vs, fs, material("ojo", "#ffffff", 0.25, vertice=True), np.array(cs))


def pelo(nombre, color="#5b4636", largo=0.10, volumen=1.0, flequillo=False, entradas=0.0, semilla=3, triangulos=5000, cola=False, calva=0.0, ruleros=False):
    """Casco de pelo con mechones."""
    c = Campo(0.0042, k=0.014)
    base_, osc = srgb(color), srgb(color) * 0.55
    rng = np.random.default_rng(semilla)
    g = 0.007 * volumen
    c.elipsoide(v(0, -0.020, 0.050), v(0.081 + g, 0.095 + g, 0.087 + g), color=base_)
    c.elipsoide(v(0, 0.088, -0.010 - entradas * 0.0), v(0.071, 0.062, 0.062 + entradas * 0.03), k=0.012, modo="resta", color=None)
    if largo > 0.02:
        for a in np.linspace(75, 285, 26):
            r = np.radians(a)
            d = v(np.sin(r), np.cos(r), 0)
            p0 = v(0, -0.018, 0.045) + d * v(0.080, 0.092, 1) * (1 + 0.05 * volumen)
            L = largo * rng.uniform(0.8, 1.15)
            p1 = p0 + v(d[0] * 0.012, d[1] * 0.006, -0.05 - L * 0.4) + rng.normal(size=3) * 0.004
            p2 = p1 + v(-d[0] * 0.010 * rng.uniform(0, 2), d[1] * -0.004, -L * 0.6) + rng.normal(size=3) * 0.006
            t = rng.uniform(0.75, 1.1)
            c.cadena([p0, p1, p2], [0.013 * volumen, 0.012 * volumen, 0.004], color=base_ * t, k=0.007)
    if calva:
        c.elipsoide(v(0, 0.012, 0.125), v(0.088, 0.125, 0.092 * calva), k=0.012, modo="resta", color=None)
    if ruleros:
        for fila, (y, zz) in enumerate(((0.055, 0.105), (0.015, 0.137), (-0.035, 0.142), (-0.082, 0.112))):
            for x in (-0.052, 0.0, 0.052):
                q = v(x, y, zz - 0.32 * abs(x))
                c.capsula(q - v(0.021, 0, 0.004 * np.sign(x)), q + v(0.021, 0, -0.004 * np.sign(x)), 0.0165, color=srgb("#a86a78"), k=0.003)
    if cola:
        c.cadena([v(0, -0.10, 0.05), v(0, -0.135, 0.01), v(0.01, -0.125, -0.09)], [0.022, 0.026, 0.008], color=base_, k=0.012)
    c.deformar(lambda p: 0.0022 * np.sin(np.arctan2(p[:, 0], p[:, 1] + 0.02) * 46 + 3 * ruido3(p, 0.05, semilla)))

    def pinta(p, n, col):
        s = np.sin(np.arctan2(p[:, 0], p[:, 1] + 0.02) * 46 + 3 * ruido3(p, 0.05, semilla))
        return col * (0.80 + 0.25 * s)[:, None]
    return de_campo(nombre, c, "pelo", min(triangulos, 700), 128, pinta)


def gorro(nombre="gorro", color="#b8812c", color2="#8a3b2a", pompon=True, triangulos=6000, hundido=0.0):
    """Gorro de lana con dobladillo grueso y pompón."""
    c = Campo(0.0042, k=0.012)
    a, b = srgb(color), srgb(color2)
    inc = unit(v(0, 0.24, 1))
    o = v(0, -0.018, 0.050 - hundido)
    c.elipsoide(o + v(0, -0.004, 0.022), v(0.094, 0.108, 0.098), color=a)
    c.semiespacio(o - inc * 0.014, -inc, k=0.006)
    for h, r in ((-0.008, 0.0100), (0.006, 0.0115), (0.020, 0.0100)):
        for t in np.linspace(0, 2 * np.pi, 40, endpoint=False):
            q = o + inc * h + v(np.cos(t) * 0.0875, np.sin(t) * 0.1015, 0)
            q = q - inc * ((q - o) @ inc - h)
            c.elipsoide(q, v(1, 1, 1) * r, color=a * 0.88, k=0.010)
    if pompon:
        c.elipsoide(o + v(0, -0.016, 0.134), v(0.032, 0.032, 0.030), color=b, k=0.004)
        c.deformar(lambda p: np.where(p[:, 2] > 0.150 - hundido, 0.0048 * ruido3(p, 0.012, 3), 0.0012 * ruido3(p, 0.02, 5)))

    def franja(p):
        z = np.abs(((p[:, 0] + p[:, 1] * 0.7) / 0.024) % 1 - 0.5) * 0.014 - 0.0035
        return np.abs(p[:, 2] - 0.05 + hundido - 0.060 + z) - 0.0085

    def pinta(p, n, col):
        return np.where((franja(p) < 0)[:, None], b, col)
    return de_campo(nombre, c, "lana_gorro", 560, 128, pinta)
