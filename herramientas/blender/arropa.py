"""Lo que da miedo: la gente tapada hasta la oreja, quien la tapa, y la cámara con que se lo ve.
Uso: arropa.py bulto:<quien>[:postura:salida] | piernas:<media|sentada|codo> | doblada | quien:<pose|cabeza> | yo:sentado | cama | camara | pov"""
import sys, os
sys.path.insert(0, os.path.dirname(__file__))
from persona import *
import persona
from cabeza import *
from posturas import POSTURAS, MANO_MEJILLA
from hornear import TEX_H
from scipy.ndimage import distance_transform_edt, gaussian_filter, grey_dilation, zoom
from PIL import Image
from gente import GENTE
import cabeza as cab

# ------------------------------------------------------------ telas
def cuadros(a, b, c, t=0.17):
    a, b, c = (np.array([int(q[i:i + 2], 16) for i in (1, 3, 5)], float) / 255 for q in (a, b, c))
    def f(x, y):
        u, w = np.abs((x / t) % 1 - 0.5) * 2, np.abs((y / t) % 1 - 0.5) * 2
        k = ((u < 0.48).astype(float) + (w < 0.48)) / 2
        r = ((np.abs(u - 0.78) < 0.05) | (np.abs(w - 0.78) < 0.05)).astype(float) * 0.55
        o = a * (1 - k[..., None]) + b * k[..., None]
        return o * (1 - r[..., None]) + c * r[..., None]
    return f


def lisa(a, raya=None, en=(), ancho=0.035):
    a = np.array([int(a[i:i + 2], 16) for i in (1, 3, 5)], float) / 255
    r = np.array([int((raya or "#000000")[i:i + 2], 16) for i in (1, 3, 5)], float) / 255
    def f(x, y):
        o = np.ones(x.shape + (3,)) * a
        for e in en:
            o = np.where((np.abs(y - e) < ancho)[..., None], r, o)
        return o
    return f


def retazos(cols, t=0.21, semilla=3):
    cs = np.array([[int(q[i:i + 2], 16) for i in (1, 3, 5)] for q in cols], float) / 255
    rng = np.random.default_rng(semilla)
    M = rng.integers(0, len(cs), (40, 40))
    def f(x, y):
        i, j = np.floor(x / t).astype(int) + 20, np.floor(y / t).astype(int) + 20
        o = cs[M[i % 40, j % 40]]
        b = np.minimum(np.abs((x / t) % 1 - 0.5), np.abs((y / t) % 1 - 0.5))
        u = np.maximum(np.abs((x / t) % 1 - 0.5), np.abs((y / t) % 1 - 0.5))
        return o * np.where(u > 0.465, 0.55, 1.0)[..., None]
    return f


MANTAS = {
    "dee": cuadros("#4a2620", "#2a1c1a", "#41352a"),
    "flaco": lisa("#4d4f3c", "#2c2d24", (0.52,)),                      # de ejército
    "muchacho": retazos(["#5a4a3e", "#4b5560", "#6b5a42", "#54402f", "#454a40", "#6e5148"]),
    "hamaca": lisa("#6a6257", "#7d3b2e", (0.40, 0.49), 0.022),         # gris de hospital, con dos rayas
    "senora": cuadros("#4c4a55", "#2f2f3a", "#5b5450", 0.13),
    "enorme": lisa("#3f4a55", "#5c6872", (0.50,), 0.05),
    "barbudo": cuadros("#40492f", "#23291c", "#544b32", 0.21),
}


def rasterizar(objs, lo, n, paso):
    """Altura máxima del cuerpo visto desde arriba."""
    H = np.full((n[1], n[0]), -1.0)
    for o in objs:
        me = o.data
        me.calc_loop_triangles()
        p = leer(o)[0]
        for t in me.loop_triangles:
            a, b, c = p[list(t.vertices)]
            q = np.stack([a, b, c])
            i0 = np.maximum(np.floor((q[:, :2].min(0) - lo) / paso).astype(int), 0)
            i1 = np.minimum(np.ceil((q[:, :2].max(0) - lo) / paso).astype(int) + 1, n)
            if (i1 <= i0).any():
                continue
            X, Y = np.meshgrid(np.arange(i0[0], i1[0]) * paso + lo[0], np.arange(i0[1], i1[1]) * paso + lo[1])
            det = (b[0] - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (b[1] - a[1])
            if abs(det) < 1e-12:
                continue
            w1 = ((X - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (Y - a[1])) / det
            w2 = ((b[0] - a[0]) * (Y - a[1]) - (X - a[0]) * (b[1] - a[1])) / det
            w0 = 1 - w1 - w2
            d = (w0 > -0.05) & (w1 > -0.05) & (w2 > -0.05)
            z = w0 * a[2] + w1 * b[2] + w2 * c[2]
            v_ = H[i0[1]:i1[1], i0[0]:i1[0]]
            v_[d] = np.maximum(v_[d], z[d])
    return H


def manta(nombre, H, lo, paso, tela, borde, triangulos=620, tam=256, semilla=1, grueso=0.018, hundida=0.0, margen=0.075, mat="manta", cierra=0.26):
    """Una cobija echada sobre un relieve y metida por los bordes. borde(X, Y): hasta dónde llega (negativo adentro)."""
    ny, nx = H.shape
    X, Y = np.meshgrid(np.arange(nx) * paso + lo[0], np.arange(ny) * paso + lo[1])
    r = int(0.20 / paso)
    yy, xx = np.mgrid[-r:r + 1, -r:r + 1]
    cono = -np.hypot(xx, yy) * paso * 0.95
    B = np.where(H < 0, 0.0, H)
    T = grey_dilation(B, structure=cono, mode="nearest")
    T = np.maximum(T * 0.82 + gaussian_filter(B, 0.030 / paso) * 0.18, B + 0.004)
    T = gaussian_filter(T, 0.018 / paso) + grueso
    # hasta dónde: el cuerpo ensanchado y sin huecos (la tela salta de una pierna a la otra), y no más arriba que el cuello
    A = np.pad(distance_transform_edt(H < 0.02) * paso < cierra, 4)
    lleno = (distance_transform_edt(A) * paso > cierra)[4:-4, 4:-4] | (H >= 0.02)
    d = distance_transform_edt(~lleno) * paso - distance_transform_edt(lleno) * paso - margen
    d = gaussian_filter(np.maximum(d, borde(X, Y)), 0.012 / paso)
    d = d + 0.010 * ruido3(np.stack([X, Y, X * 0], -1).reshape(-1, 3), 0.12, semilla).reshape(X.shape)
    den = np.clip(-d, 0, None)
    # arrugas: bajan de lo alto hacia el borde, y una costura hundida entre las piernas
    P = np.stack([X, Y, X * 0], -1).reshape(-1, 3)
    gx, gy = np.gradient(gaussian_filter(T, 0.05 / paso), paso)[::-1]
    a = np.arctan2(gy, gx)
    lado = (-np.sin(a) * X + np.cos(a) * Y)
    pl = np.sin(lado * 2 * np.pi / 0.085 + 2.6 * ruido3(P, 0.16, semilla + 3).reshape(X.shape)) * np.clip(np.hypot(gx, gy) * 1.2, 0, 1)
    Z = T + 0.0055 * gaussian_filter(pl, 1.0) + 0.006 * ruido3(P, 0.10, semilla + 7).reshape(X.shape)
    cae = np.sqrt(np.clip(den / 0.085, 0, 1))
    Z = np.where(d < 0, np.minimum(Z, Z * cae) - 0.004, -0.05) - hundida
    # malla: el borde sigue unos centímetros bajo tierra y ahí no se ve si es parejo
    m = d < 0.022
    idx = np.full(m.shape, -1); idx[m] = np.arange(m.sum())
    vs = np.stack([X[m], Y[m], Z[m]], 1)
    q = m[:-1, :-1] & m[1:, :-1] & m[:-1, 1:] & m[1:, 1:]
    j, i = np.nonzero(q)
    fs = np.stack([idx[j, i], idx[j, i + 1], idx[j + 1, i + 1], idx[j + 1, i]], 1)
    ob = malla(nombre, vs, fs.tolist())
    aplicar(ob, "DECIMATE", ratio=min(1, triangulos / (2 * len(fs))))
    me = ob.data
    me.polygons.foreach_set("use_smooth", np.ones(len(me.polygons), dtype=bool))
    # textura plana, con las sombras de los pliegues ya pintadas
    x0, x1, y0, y1 = X[m].min(), X[m].max(), Y[m].min(), Y[m].max()
    u = np.linspace(x0, x1, tam); w = np.linspace(y0, y1, tam)
    U, W = np.meshgrid(u, w)
    from scipy.ndimage import map_coordinates
    def saca(F):
        return map_coordinates(F, [(W - lo[1]) / paso, (U - lo[0]) / paso], order=1, mode="nearest")
    fino = Z - gaussian_filter(Z, 0.035 / paso)
    nx_, ny_ = np.gradient(gaussian_filter(Z, 0.8), paso)[::-1]
    luz = 1 + np.clip(-(nx_ * 0.25 + ny_ * 0.45) * 0.5, -0.32, 0.30) + np.clip(fino / 0.010, -1, 1) * 0.26
    luz *= 0.45 + 0.55 * np.clip(den / 0.06, 0, 1)                      # el borde metido, a oscuras
    luz *= 1 - 0.30 * np.clip(np.hypot(nx_, ny_) - 0.8, 0, 1)
    col = tela(U + 0.02 * saca(fino) / 0.01, W) * saca(luz)[..., None]
    g = np.random.default_rng(semilla).normal(size=(tam, tam))
    motas = ruido3(np.stack([U, W, U * 0], -1).reshape(-1, 3), 0.09, semilla + 11, 3).reshape(U.shape)
    col = col * (1 + 0.05 * g + 0.12 * motas)[..., None]
    sucio = np.clip(ruido3(np.stack([U, W, U * 0], -1).reshape(-1, 3), 0.22, semilla + 13, 2).reshape(U.shape) - 0.15, 0, 0.6)[..., None] * 0.55
    col = np.clip(col * (1 - sucio) + np.array([0.13, 0.10, 0.07]) * sucio, 0, 1)
    os.makedirs(TEX_H, exist_ok=True)
    ruta = os.path.join(TEX_H, nombre + "_t.png")
    Image.fromarray((col[::-1] * 255).astype(np.uint8)).quantize(56, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).save(ruta)
    p = leer(ob)[0]
    li = np.empty(len(me.loops), np.int32); me.loops.foreach_get("vertex_index", li)
    uv = me.uv_layers.new(name="UVMap")
    q = np.stack([(p[li, 0] - x0) / (x1 - x0), (p[li, 1] - y0) / (y1 - y0)], 1)
    uv.data.foreach_set("uv", q.reshape(-1).astype(np.float32))
    M = bpy.data.materials.new("h_" + mat); M.use_nodes = True
    n = M.node_tree.nodes.new("ShaderNodeTexImage"); n.image = bpy.data.images.load(ruta); n.image.name = nombre; n.image.pack()
    M.node_tree.links.new(n.outputs["Color"], M.node_tree.nodes["Principled BSDF"].inputs["Base Color"])
    me.materials.clear(); me.materials.append(M)
    return ob


# ------------------------------------------------------------ la gente tapada
def ficha(n):
    if n == "dee":
        import dee
        return dict(alto=dee.ALTO, ancho=dee.ANCHO, panza=dee.PANZA, cara=dee.CARA, pecho=dee.PECHO)
    return GENTE[n]


def bulto(n, postura="mejor_lugar", salida="arropada"):
    g = ficha(n)
    if postura in POSTURAS:
        pose = POSTURAS[postura]
    else:                       # las de Dee: dee_codo, dee_media…
        import dee
        pose = dee.POSES[postura[4:]][1]
    lado = postura == "mejor_lugar"
    J = esqueleto(pose, g["alto"])
    gris = material("gris", "#808080")
    objs = [desde_campo("a", ropa_arriba(J, g["ancho"], g["panza"], 0.012, paso=0.011, pecho=g.get("pecho", 0)), gris, 5000),
            desde_campo("b", ropa_abajo(J, g["ancho"], 0.012, paso=0.011), gris, 5000),
            desde_campo("c", pies(J, "medias", paso=0.010), gris, 1500)]
    paso = 0.010
    todo = np.concatenate([leer(o)[0] for o in objs])
    lo = todo[:, :2].min(0) - 0.25
    nn = np.ceil((todo[:, :2].max(0) + 0.25 - lo) / paso).astype(int)
    H = rasterizar(objs, lo, nn, paso)
    for o in objs:
        bpy.data.objects.remove(o)
    C, B = J["cuello"], J["Bh"]
    ab = -unit(J["cuello"] - J["medio"])[:2]           # hacia los pies
    der = np.array([-ab[1], ab[0]])
    def borde(X, Y):       # llega al mentón por delante y a la nuca por detrás
        q = (X - C[0]) * -ab[0] + (Y - C[1]) * -ab[1]
        l = X - C[0]
        return q - (0.055 if lado else 0.082) + (0.10 * np.clip(l - 0.02, -0.2, 0.3) if lado else -0.05 * np.clip(np.abs(l) - 0.05, 0, 0.2))
    manta("arriba", H, lo, paso, MANTAS[n], borde, semilla=len(n) + 2)
    if lado:
        piel = srgb(g["cara"].piel) * v(1.0, 0.94, 0.90)
        D, N, dedos = pose["mano_i"]
        c = Campo(0.0030, 0.01)
        mano(c, J["muneca_i"], D, N, "i", dedos, s=1.12 * J["s"], color=piel, grueso=0.8 + 0.25 * g["ancho"], unas=True, menique_largo=1.35)
        d = unit(J["muneca_i"] - J["codo_i"])              # el puño que asoma
        c.capsula(J["muneca_i"] - d * 0.10, J["muneca_i"] - d * 0.02, 0.040, 0.034, srgb("#8d8472"), k=0.01)
        de_campo("mano_i", c, "piel", 620, 128, relajar=0, gasto=0.05)
    M = np.eye(4)
    M[:3, :3] = J["Bh"] * J["s"] * 1.05
    M[:3, 3] = J["craneo"]
    vacio("cabeza", M)
    exportar(f"{n}_{salida}")


def piernas(que):
    """La cobija que le queda sobre las piernas a Dee cuando se incorpora."""
    import dee
    g = ficha("dee")
    J = esqueleto(dee.POSES[que][1], g["alto"])
    gris = material("gris", "#808080")
    objs = [desde_campo("b", ropa_abajo(J, g["ancho"], 0.012, paso=0.011), gris, 5000), desde_campo("c", pies(J, "medias", paso=0.010), gris, 1500)]
    paso = 0.010
    todo = np.concatenate([leer(o)[0] for o in objs])
    lo = todo[:, :2].min(0) - 0.25
    nn = np.ceil((todo[:, :2].max(0) + 0.25 - lo) / paso).astype(int)
    H = rasterizar(objs, lo, nn, paso)
    for o in objs:
        bpy.data.objects.remove(o)
    P = J["pelvis"]
    ar = unit((P - (J["tobillo_i"] + J["tobillo_d"]) / 2)[:2])        # de los pies a la cadera
    def borde(X, Y):       # caída en el regazo, sin orden
        q, l = (X - P[0]) * ar[0] + (Y - P[1]) * ar[1], (X - P[0]) * ar[1] - (Y - P[1]) * ar[0]
        return q + 0.13 + 0.05 * np.sin(l * 13) + 0.02 * np.sin(l * 31)
    manta("cobija", H, lo, paso, MANTAS["dee"], borde, triangulos=620, tam=192, semilla=8, margen=0.045, grueso=0.075)
    exportar("cobija_" + que)


def doblada():
    """La cobija de Dee, doblada en cuatro."""
    paso = 0.008
    lo = np.array([-0.36, -0.32]); nn = (90, 80)
    X, Y = np.meshgrid(np.arange(nn[0]) * paso + lo[0], np.arange(nn[1]) * paso + lo[1])
    d = np.maximum(np.abs(X) - 0.22, np.abs(Y) - 0.16)
    H = np.where(d < 0, 0.085 + 0.012 * np.sin(Y * 9), -1.0)
    manta("arriba", H, lo, paso, MANTAS["dee"], lambda x, y: np.full(x.shape, -9.0), triangulos=120, tam=96, semilla=4, margen=0.012, cierra=0.04)
    exportar("cobija_doblada")


# ------------------------------------------------------------ quien tapa
Q_ALTO = 2.06
Q_MED = dict(brazo=0.350, antebrazo=0.325, muslo=0.440, pierna=0.440, torso=0.50, cuello=0.150, hombro=0.150, cadera=0.072)      # lo que estira dormir tanto
Q_PIEL = "#a8957f"
Q_CARA = Cara(piel=Q_PIEL, ancho=0.86, papada=0.0, nariz=1.15, edad=1.0, ceja="#6f675a", rubor=0.05, ojeras=1.0, menton=1.12, orejas=1.15)
Q_CARA.ojos = {"vacios": True}
cab.EXPRESION["vacia"] = (0.0066, 0.003, -0.004, -0.0010, 0.0)
cab.BOSTEZO["vacia"] = 1.0
cab.EXPRESION["duerme"] = (0.0, 0.002, -0.002, -0.0022, 0.0045)       # la boca un poco abierta

zq = 0.885
MANO_LARGA = dict(indice=(10, 14, 10, 4), medio=(12, 18, 10, 0), anular=(16, 20, 12, -4), menique=(4, 6, 4, -46), pulgar=(34, 14, 12))
MANO_CUELGA = dict(indice=(16, 22, 14, 3), medio=(18, 24, 14, 0), anular=(20, 26, 14, -3), menique=(6, 8, 6, -44), pulgar=(22, 14, 12))
LADEADA = ((-0.97, 0.16, 0.20), (0.05, 0.95, -0.30))       # la cabeza acostada sobre el hombro
PQ = dict(pelvis=(0, 0, zq), tronco=(-0.02, 0.0, 1), tronco2=(-0.05, 0.13, 0.99), frente=(0, 1, 0), cabeza=LADEADA, cabeza_mueve=(-0.03, 0.02, -0.01),
          hombro_i=(0.015, 0.02, 0.035), hombro_d=(-0.015, 0.02, -0.035),
          brazo_i=((-0.09, 0.02, -1), (0.03, 0.12, -0.99)), brazo_d=((0.09, 0.03, -1), (-0.03, 0.14, -0.99)),
          mano_i=((0.02, 0.10, -1.0), (0.94, -0.30, 0.0), MANO_CUELGA), mano_d=((-0.02, 0.10, -1.0), (-0.94, -0.30, 0.0), MANO_CUELGA),
          pierna_i=((-0.02, 0.04, -1), (0.0, -0.06, -1), (-0.10, 0.99, -0.02)), pierna_d=((0.02, 0.02, -1), (0.0, -0.04, -1), (0.10, 0.99, -0.02)))


def con(b, **k):
    d = dict(b); d.update(k); return d


POSES_Q = {
    "parado": PQ,
    "paso_a": con(PQ, pelvis=(0.01, 0, zq - 0.015), pierna_i=((-0.02, 0.27, -0.96), (0.0, -0.02, -1), (-0.06, 0.99, 0.08)), pierna_d=((0.02, -0.15, -0.99), (0.0, -0.32, -0.95), (0.08, 0.92, -0.38))),
    "paso_b": con(PQ, pelvis=(-0.01, 0, zq - 0.015), pierna_d=((0.02, 0.27, -0.96), (0.0, -0.02, -1), (0.06, 0.99, 0.08)), pierna_i=((-0.02, -0.15, -0.99), (0.0, -0.32, -0.95), (-0.08, 0.92, -0.38))),
    # agachado sobre alguien, con el borde de la cobija entre los dedos
    "tapa": con(PQ, pelvis=(0, -0.22, zq - 0.06), tronco=(0, 0.72, 0.69), tronco2=(-0.04, 0.95, 0.30), frente=(0, 0.30, -0.95), frente_pelvis=(0, 0.8, -0.6), cabeza=((-0.92, 0.38, -0.05), (0.05, 0.10, -0.99)),
                brazo_i=((-0.10, 0.40, -0.91), (0.05, 0.28, -0.96)), brazo_d=((0.10, 0.40, -0.91), (-0.05, 0.28, -0.96)),
                mano_i=((0.06, 0.50, -0.86), (0.2, -0.8, -0.5), MANO_LARGA), mano_d=((-0.06, 0.50, -0.86), (-0.2, -0.8, -0.5), MANO_LARGA),
                pierna_i=((-0.03, 0.30, -0.95), (0.0, -0.20, -0.98), (-0.10, 0.99, 0.0)), pierna_d=((0.03, 0.30, -0.95), (0.0, -0.20, -0.98), (0.10, 0.99, 0.0))),
    # de rodillas al lado, una mano en la tierra y la otra subiendo la cobija
    "rodillas": con(PQ, pelvis=(0, -0.20, 0.36), tronco=(0, 0.66, 0.75), tronco2=(-0.05, 0.90, 0.42), frente=(0, 0.42, -0.90), frente_pelvis=(0, 0.75, -0.66), cabeza=((-0.90, 0.42, 0.10), (0.02, 0.50, -0.86)),
                    brazo_i=((-0.20, 0.30, -0.93), (-0.05, 0.05, -1)), brazo_d=((0.16, 0.66, -0.73), (-0.05, 0.80, -0.60)),
                    mano_i=((-0.1, 0.98, -0.18), (0, -0.1, -1), MANO_LARGA), mano_d=((-0.05, 0.86, -0.50), (-0.1, -0.5, -0.86), MANO_LARGA),
                    pierna_i=((-0.06, 0.62, -0.78), (0.0, -0.99, -0.10), (0.0, -0.99, -0.12)), pierna_d=((0.06, 0.62, -0.78), (0.0, -0.99, -0.10), (0.0, -0.99, -0.12))),
}


def camison(J, semilla=5):
    """Camisón largo de dormir, viejo: hombros caídos, sin forma, hasta media pierna."""
    s = J["s"]
    c = Campo(0.0080, k=0.05)
    P, M, C, Bp, Bc = J["pelvis"], J["medio"], J["cuello"], J["Bp"], J["Bc"]
    col, osc = srgb("#8b8472"), srgb("#6d6757")
    c.elipsoide(C - Bc[:, 2] * 0.13 * s, np.array([0.122, 0.086, 0.150]) * s, Bc, col)
    c.capsula(C - Bc[:, 2] * 0.16 * s, P, 0.104 * s, 0.108 * s, col, k=0.05, aplasta=(unit(Bc[:, 1] + Bp[:, 1]), 0.74))
    bajas = []
    for l, sg in (("i", -1), ("d", 1)):
        H, E, W = J["hombro_" + l], J["codo_" + l], J["muneca_" + l]
        c.capsula(C + (Bc[:, 2] * 0.010 + sg * Bc[:, 0] * 0.035) * s, H - Bc[:, 2] * 0.02 * s, 0.040 * s, 0.045 * s, col, k=0.05)
        fin = E + (W - E) * 0.72                                        # le queda corto de mangas
        c.capsula(H, E, 0.047 * s, 0.043 * s, col)
        c.capsula(E, fin, 0.043 * s, 0.040 * s, col)
        d = unit(W - E)
        c.capsula(fin + d * 0.004, fin + d * 0.06, 0.034 * s, 0.034 * s, None, k=0.004, modo="resta")
        K, R, T = J["cadera_" + l], J["rodilla_" + l], J["tobillo_" + l]
        baja = R + (T - R) * 0.42
        c.capsula(K, R, 0.090 * s, 0.084 * s, col, k=0.10)
        c.capsula(R, baja, 0.084 * s, 0.088 * s, col, k=0.10)
        bajas.append((R, baja, unit(T - R)))
    (R0, b0, e0), (R1, b1, e1) = bajas                       # la tela salta de una pierna a la otra: es un camisón, no un pantalón
    for t in (0.25, 0.5, 0.75):
        c.capsula(P + (J["cadera_d"] - J["cadera_i"]) * (t - 0.5), R0 * (1 - t) + R1 * t, 0.100 * s, 0.082 * s, col, k=0.08)
        c.capsula(R0 * (1 - t) + R1 * t, b0 * (1 - t) + b1 * t, 0.082 * s, 0.086 * s, col, k=0.08)
    for R, baja, e in bajas:
        c.capsula(baja + e * 0.050 * s, baja + e * 0.22 * s, 0.080 * s, 0.10 * s, None, k=0.006, modo="resta")
    m_, e_ = (b0 + b1) / 2, unit(e0 + e1)
    c.capsula(m_ + e_ * 0.050 * s, m_ + e_ * 0.22 * s, 0.080 * s, 0.10 * s, None, k=0.006, modo="resta")
    c.capsula(C + Bc[:, 2] * 0.01 * s, C + Bc[:, 2] * 0.10 * s, 0.050 * s, 0.056 * s, None, k=0.01, modo="resta")
    f = pliegues(J, 1.5, semilla, 0.07)
    ej = unit(Bp[:, 2] + Bc[:, 2])
    def cuelga(p):        # la tela pesa: canales de arriba abajo
        q = p - P
        a = np.arctan2(q @ Bp[:, 0], q @ Bp[:, 1])
        b = np.clip(-(q @ ej) / 0.25 + 0.6, 0, 1)
        return f(p) + 0.006 * b * np.sin(a * 11 + 2.5 * ruido3(p, 0.25, semilla + 4))
    c.deformar(cuelga)
    def pinta(p, n, col):
        q = p - P
        h = np.minimum.reduce([np.linalg.norm(p - J["rodilla_" + l], axis=1) for l in "id"])
        tierra = np.clip(1.15 - h / (0.15 * s), 0, 1) * (0.6 + 0.4 * ruido3(p, 0.03, 8))
        bajo = np.clip((-(q @ v(0, 0, 1)) - 0.34) / 0.30, 0, 1) * (0.7 + 0.5 * ruido3(p, 0.06, 9))
        s_ = np.clip(np.maximum(tierra, bajo), 0, 0.92)[:, None]
        man = np.clip(ruido3(p, 0.09, 21, 3) - 0.25, 0, 1)[:, None] * 0.5
        x = (p - C) @ Bc
        bot = (n @ Bc[:, 1] > 0.2) & (np.abs(x[:, 0]) < 0.004) & (x[:, 2] > -0.22) & (x[:, 2] < 0)
        col = col * (1 - man) + srgb("#5f543c") * man
        col = np.where(bot[:, None], col * 0.4, col)
        return col * (1 - s_) + srgb("#241a12") * s_
    de_campo("arriba", c, "camison", 1250, 256, pinta, oclusion=0.85, gasto=0.12)


def quien(que):
    antes = dict(persona.MED)
    persona.MED.update(Q_MED)
    J = esqueleto(POSES_Q[que], Q_ALTO)
    pose = POSES_Q[que]
    bajo = min(J["tobillo_i"][2], J["tobillo_d"][2]) - (0.060 if que != "rodillas" else 0.055) * J["s"]
    pose = con(pose, pelvis=tuple(np.array(pose["pelvis"]) - v(0, 0, bajo)))
    J = esqueleto(pose, Q_ALTO)
    camison(J)
    piel = srgb(Q_PIEL)
    # piernas flacas y pies descalzos con tierra
    c = pies(J, "descalzo", piel=Q_PIEL, paso=0.0055)
    for l in "id":
        c.capsula(J["rodilla_" + l], J["tobillo_" + l], 0.050, 0.036, piel, k=0.02)
    def barro(p, n, col):
        h = np.minimum.reduce([np.linalg.norm(p - J["punta_" + l], axis=1) for l in "id"])
        b = np.clip(1.1 - h / 0.20 + 0.5 * ruido3(p, 0.02, 4), 0, 0.9)[:, None]
        ven = np.clip(ruido3(p, 0.03, 14, 2) - 0.3, 0, 1)[:, None] * 0.5
        col = col * (1 - ven) + srgb("#5d5a62") * ven
        return col * (1 - b) + srgb("#1d1510") * b
    de_campo("pies", c, "piel", 760, 128, barro)
    # el cuello, demasiado largo, doblado hasta el hombro
    c = Campo(0.0050, 0.02)
    C, o, Bh = J["cuello"], J["craneo"], J["Bh"]
    base_, fin = C - J["Bc"][:, 2] * 0.03, o - Bh[:, 2] * 0.045 - Bh[:, 1] * 0.020
    curva = [base_, C + J["Bc"][:, 2] * 0.055, (C + J["Bc"][:, 2] * 0.085 + fin) / 2 + J["Bc"][:, 2] * 0.030, fin]
    c.cadena(curva, [0.058, 0.044, 0.042, 0.046], color=piel, k=0.03)
    for sg in (-1, 1):          # tendones
        c.cadena([base_ + J["Bc"] @ v(sg * 0.030, 0.045, 0), curva[1] + J["Bc"] @ v(sg * 0.026, 0.034, 0), curva[2] + J["Bc"] @ v(0.010 + sg * 0.012, 0.040, 0)], [0.008, 0.008, 0.007], color=piel, k=0.014)
    de_campo("cuello", c, "piel", 260, 64, gasto=0.08)
    for l in "id":
        D, N, dedos = pose["mano_" + l]
        c = Campo(0.0030, 0.01)
        mano(c, J["muneca_" + l], D, N, l, dedos, s=1.22, color=piel, grueso=0.88, unas=True, menique_largo=1.30)
        c.capsula(J["muneca_" + l] - unit(J["muneca_" + l] - J["codo_" + l]) * 0.13, J["muneca_" + l], 0.032, 0.026, piel, k=0.02)
        def sucia(p, n, col):
            q = np.linalg.norm(p - J["muneca_" + l], axis=1)
            b = np.clip((q - 0.13) / 0.09 + 0.4 * ruido3(p, 0.012, 6), 0, 0.75)[:, None]
            return col * (1 - b) + srgb("#2a1f17") * b
        de_campo("mano_" + l, c, "piel", 820, 128, sucia, relajar=0, gasto=0.05)
    M = np.eye(4)
    M[:3, :3] = J["Bh"] * J["s"] * 0.98
    M[:3, 3] = J["craneo"]
    vacio("cabeza", M)
    exportar("quien_" + que)
    persona.MED.update(antes)


def quien_cabeza():
    for e, nom in (("duerme", "dormida"), ("vacia", "vacia")):
        objs = cara("quien_" + nom, Q_CARA, e, semilla=23, triangulos=2600)
        for o in objs:
            o.name = o.name.replace(e, nom)
            o.data.name = o.name
            if o.name.startswith("ojos_"):
                o.data.materials[0].name = "ojo_quien"
    pelo("pelo", "#5a5346", 0.045, 0.45, semilla=9, triangulos=600, calva=0.95)
    exportar("quien_cabeza")


# ------------------------------------------------------------ quien juega, visto de espaldas en la cinta
def yo():
    T = dict(pelvis=(0, 0, 0.46), tronco=(0, 0.10, 1), tronco2=(0, 0.34, 0.94), frente=(0, 1, 0), cabeza=((0, 0.34, 0.94), (0, 0.93, -0.36)),
             brazo_i=((-0.22, 0.42, -0.88), (0.30, 0.90, -0.10)), brazo_d=((0.22, 0.42, -0.88), (-0.30, 0.90, -0.10)),
             pierna_i=((-0.18, 0.98, -0.02), (0.02, -0.06, -1), (-0.15, 0.98, -0.02)), pierna_d=((0.18, 0.98, -0.02), (-0.02, 0.10, -1), (0.15, 0.98, -0.02)),
             mano_i=((0.5, 0.85, 0.0), (0.3, 0, -1), MANO_SUELTA), mano_d=((-0.5, 0.85, 0.0), (-0.3, 0, -1), MANO_SUELTA))
    J = esqueleto(T, 1.70)
    c = ropa_arriba(J, 1.10, 0.02, 0.020, "#4d5238", "#3a3e2b", cuello="alto", semilla=8, faldon=0.10)
    col = srgb("#474b34")
    Bh, o = J["Bh"], J["craneo"]
    c.elipsoide(o + Bh @ v(0, -0.018, 0.030), v(0.108, 0.122, 0.122), Bh, col, k=0.03)          # la capucha
    c.capsula(J["cuello"], o - Bh @ v(0, 0.03, 0.05), 0.085, 0.092, col, k=0.05)
    c.elipsoide(o + Bh @ v(0, 0.125, 0.0), v(0.080, 0.080, 0.105), Bh, None, k=0.02, modo="resta")
    de_campo("arriba", c, "franela_lisa", 1100, 256)
    de_campo("abajo", ropa_abajo(J, 1.0, 0.012, "#3a3f47", "#3a3f47", semilla=6), "mezclilla", 700, 128)
    de_campo("pies", pies(J, "botas", "#3a2c20"), "cuero", 360, 128)
    for l in "id":
        D, N, dedos = T["mano_" + l]
        c = Campo(0.0036, 0.01); mano(c, J["muneca_" + l], D, N, l, dedos, color=srgb("#b98663"))
        de_campo("mano_" + l, c, "piel", 320, 64, relajar=0)
    exportar("yo_sentado")


# ------------------------------------------------------------ una cama tendida en medio del bosque
def cama():
    paso = 0.010
    lo = np.array([-0.62, -1.15]); n = np.array([125, 225])
    X, Y = np.meshgrid(np.arange(n[0]) * paso + lo[0], np.arange(n[1]) * paso + lo[1])
    f = lambda q, a, b: np.clip((b - np.abs(q)) / a, 0, 1)
    H = np.where((np.abs(X) < 0.36) & (Y > -0.92) & (Y < 0.62), 0.105 * np.sqrt(f(X, 0.12, 0.37)) * np.sqrt(np.clip((Y + 0.93) / 0.12, 0, 1)), -1.0)
    # una esquina doblada, como para que alguien entre
    d = (X - 0.05) * 0.62 + (Y - 0.40) * 0.78
    dob = (d > 0) & (H > 0)
    H = np.where(dob, H * 0.35, H)
    H = np.where((np.abs(d + 0.05) < 0.055) & (H > 0), H + 0.030, H)
    H = np.where(H > 0, np.maximum(H - 0.012 * (np.abs((Y / 0.24) % 1 - 0.5) > 0.46), 0.024), H)
    manta("saco", H, lo, paso, lambda x, y: np.where((((x - 0.05) * 0.62 + (y - 0.40) * 0.78) > -0.02)[..., None], cuadros("#7a6a52", "#5c4b38", "#8c7f66", 0.09)(x, y), lisa("#46503f", "#2f362b", (0.10,), 0.012)(x, y)),
          lambda X_, Y_: np.abs(X_) - 0.44, triangulos=560, semilla=4, grueso=0.006, margen=0.02, cierra=0.05)
    exportar("cama")


def camara():
    """Videocámara de 1993 con un visor ruso pegado adelante. Mira a +y; se apoya en z = 0."""
    from taller import Pieza
    p = Pieza()
    N, G = "#1f2022", "#3a3b3e"
    p.caja(v(0, 0, 0.055), (0.036, 0.085, 0.045), N, bisel=0.008)
    p.caja(v(0.040, -0.010, 0.055), (0.006, 0.060, 0.036), G, bisel=0.003)           # la tapa del casete
    p.caja(v(-0.004, -0.060, 0.112), (0.018, 0.055, 0.015), N, bisel=0.005)          # el visor de mirar
    p.cilindro(v(-0.004, -0.112, 0.112), v(-0.004, -0.138, 0.112), 0.019, "#141415", lados=10)
    p.cilindro(v(0, 0.080, 0.058), v(0, 0.118, 0.058), 0.030, "#17181a", lados=12)
    p.cilindro(v(0, 0.112, 0.058), v(0, 0.205, 0.058), 0.034, "#3d4636", lados=12)      # el ruso, verde oliva
    p.cilindro(v(0, 0.200, 0.058), v(0, 0.215, 0.058), 0.038, "#23281f", lados=12)
    p.cilindro(v(0, 0.2145, 0.058), v(0, 0.2160, 0.058), 0.029, "#1b3a2c", lados=12)
    p.cilindro(v(0, 0.104, 0.058), v(0, 0.132, 0.058), 0.0365, "#8d8f8a", lados=12)     # cinta
    p.caja(v(0.0, 0.16, 0.099), (0.012, 0.024, 0.010), "#3d4636", bisel=0.002)
    p.caja(v(-0.037, 0.0, 0.058), (0.004, 0.058, 0.020), "#2a2622", bisel=0.002)
    p.caja(v(0, -0.088, 0.045), (0.028, 0.012, 0.034), "#2b2c2f", bisel=0.004)         # la pila
    p.caja(v(0.012, 0.074, 0.104), (0.003, 0.004, 0.002), "#7d1f17")
    p.objeto("camara", "plastico_reloj", 0.4, suave=True)
    exportar("camara")


def pov():
    """La cobija que alguien te sube hasta el mentón, y sus manos encima. Origen en el borde; -y hacia los pies."""
    paso = 0.012
    lo = np.array([-0.60, -1.10]); n = np.array([100, 100])
    X, Y = np.meshgrid(np.arange(n[0]) * paso + lo[0], np.arange(n[1]) * paso + lo[1])
    H = np.where((np.abs(X) < 0.56) & (Y < 0.0), 0.10 - 0.42 * X ** 2 - 0.05 * Y + 0.035 * np.exp(-((Y + 0.035) / 0.028) ** 2), -1.0)
    manta("cobija", H, lo, paso, cuadros("#4a4336", "#2a2620", "#5b5140", 0.12), lambda a, b: np.maximum(np.abs(a) - 0.55, b + 0.005), triangulos=520, semilla=6, grueso=0.004, margen=0.0, cierra=0.03)
    piel = srgb(Q_PIEL)
    for l, sg in (("i", 1), ("d", -1)):       # quien tapa está enfrente: su izquierda queda a la derecha
        W = v(sg * 0.235, -0.235, 0.150)
        c = Campo(0.0028, 0.01)
        mano(c, W, v(-sg * 0.14, 1, -0.16), v(0.0, -0.12, -1), l, con(MANO_LARGA, indice=(16, 26, 18, 3), medio=(18, 28, 18, 0), anular=(18, 28, 18, -3)), s=1.22, color=piel, grueso=0.88, unas=True, menique_largo=1.30)
        D = unit(v(sg * 0.30, -0.80, 0.62))
        c.capsula(W, W + D * 0.17, 0.027, 0.034, piel, k=0.02)
        def sucia(p, n_, col, W=W):
            q = np.linalg.norm(p - W, axis=1)
            b = np.clip((q - 0.12) / 0.08 + 0.4 * ruido3(p, 0.012, 6), 0, 0.8)[:, None] * (p[:, 1] > W[1])[:, None]
            return col * (1 - b) + srgb("#2a1f17") * b
        de_campo("mano_" + l, c, "piel", 900, 128, sucia, relajar=0, gasto=0.05)
        c = Campo(0.006, 0.02)
        c.capsula(W + D * 0.14, W + D * 0.95, 0.052, 0.075, srgb("#8b8472"))
        c.toro(W + D * 0.145, D, 0.044, 0.010, srgb("#6d6757"), k=0.006)
        c.deformar(lambda p: 0.004 * ruido3(p, 0.06, 4) + 0.003 * np.sin((p @ D) * 60))
        de_campo("brazo_" + l, c, "camison", 260, 64)
    exportar("cobija_pov")


def _poner_cabeza(archivo, cara_):
    antes = list(bpy.context.scene.objects)
    M = bpy.data.objects["cabeza"].matrix_world.copy()
    bpy.ops.import_scene.gltf(filepath=os.path.join(MODELOS, archivo + ".glb"))
    for o in list(bpy.context.scene.objects):
        if o not in antes and o.type == "MESH":
            if ("cara" in o.name or "ojos" in o.name) and cara_ not in o.name or "gorro" in o.name:
                bpy.data.objects.remove(o); continue
            o.parent = None; o.matrix_world = M


if __name__ == "__main__":
    a = sys.argv[1].split(":")
    limpiar()
    if a[0] == "bulto":
        bulto(*a[1:])
        if not SIN_VISTA:
            _poner_cabeza(a[1] + "_cabeza", "dormida")
            vista_previa(a[1] + "_" + (a[3] if len(a) > 3 else "arropada"), ((180, 75), (100, 22)), tam=460, muestras=8)
    elif a[0] == "piernas":
        piernas(a[1])
        if not SIN_VISTA:
            vista_previa("cobija_" + a[1], ((180, 60), (100, 22)), tam=360, muestras=8)
    elif a[0] == "doblada":
        doblada()
        if not SIN_VISTA:
            vista_previa("cobija_doblada", ((30, 35),), tam=360, muestras=8)
    elif a[0] == "quien":
        if a[1] == "cabeza":
            quien_cabeza()
            if not SIN_VISTA:
                for o in list(bpy.context.scene.objects):
                    if "vacia" in o.name: o.location.x += 0.30
                vista_previa("quien_cabeza", ((0, 0), (30, 5)), tam=460, muestras=10)
        else:
            quien(a[1])
            if not SIN_VISTA:
                _poner_cabeza("quien_cabeza", "dormida")
                vista_previa("quien_" + a[1], ((0, 5), (60, 10)), tam=560, muestras=8)
    elif a[0] == "yo":
        yo(); SIN_VISTA or vista_previa("yo_sentado", ((180, 5), (120, 10)), tam=460, muestras=8)
    elif a[0] == "cama":
        cama(); SIN_VISTA or vista_previa("cama", ((20, 40),), tam=460, muestras=8)
    elif a[0] == "pov":
        pov(); SIN_VISTA or vista_previa("cobija_pov", ((180, 25), (150, 60)), tam=460, muestras=8)
    elif a[0] == "camara":
        camara(); SIN_VISTA or vista_previa("camara", ((-40, 20),), tam=460, muestras=8)
