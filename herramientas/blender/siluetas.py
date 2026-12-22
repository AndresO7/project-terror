"""Pone el cuerpo base en cada postura, lo mira desde arriba y guarda el contorno:
datos/posturas/<nombre>.json -> puntos [[x, z], ...] en metros (coordenadas de Godot),
tam (tamaño relativo del hongo en cada punto: chicos en la mano para que se lean los dedos)."""
import json, os, sys
sys.path.insert(0, os.path.dirname(__file__))
import numpy as np
from comun import *
from persona import *
from posturas import POSTURAS

DATOS = os.path.join(RAIZ, "datos", "posturas")
CUERPO, MANO = 0.024, 0.012       # cuánto se separa el contorno de la piel


def cuerpo_simple(nombre, pose, alto=1.68, ancho=1.0):
    """Cuerpo para la silueta: ropa ceñida, cabeza lisa, manos aparte."""
    J = esqueleto(pose, alto)
    gris = material("gris", "#9a948a")
    a = desde_campo(nombre + "_arriba", ropa_arriba(J, ancho, holgura=0.004, paso=0.010), gris, 4000)
    b = desde_campo(nombre + "_abajo", ropa_abajo(J, ancho, holgura=0.004, paso=0.010), gris, 4000)
    p = desde_campo(nombre + "_pies", pies(J, "medias", paso=0.009), gris, 1500)
    c = Campo(0.008, 0.03)
    c.elipsoide(J["craneo"] + J["Bh"] @ v(0, -0.005, 0.012), v(0.088, 0.110, 0.128), J["Bh"])
    c.capsula(J["cuello"], J["craneo"], 0.050, 0.044, k=0.015)
    c.capsula(J["craneo"] + J["Bh"] @ v(0, 0.09, 0.0), J["craneo"] + J["Bh"] @ v(0, 0.108, -0.02), 0.010, 0.013, k=0.01)
    h = desde_campo(nombre + "_cabeza", c, gris, 1500)
    manos = []
    for l in "id":
        D, N, dedos = pose["mano_" + l]
        m = Campo(0.004, 0.01)
        # el meñique se exagera un 30 % para que se lea
        mano(m, J["muneca_" + l], D, N, l, dedos, s=1.28 if "mejor" in nombre and l == "i" else 1.08, menique_largo=1.45 if "mejor" in nombre and l == "i" else 1.0)
        manos.append(desde_campo(nombre + "_mano_" + l, m, gris, 3000))
    return J, [a, b, p, h], manos


def contorno(fuera, lo, paso, suaviza=2.0):
    from scipy.ndimage import gaussian_filter
    from skimage.measure import find_contours
    f = gaussian_filter(np.pad(fuera, 4, constant_values=0.3), suaviza)
    cs = find_contours(f, 0.0)
    c = max(cs, key=len) - 4
    return np.stack([c[:, 1] * paso + lo[0], c[:, 0] * paso + lo[1]], 1)


def remuestrear(c, sep):
    d = np.r_[0, np.cumsum(np.linalg.norm(np.diff(np.vstack([c, c[:1]]), axis=0), axis=1))]
    n = int(d[-1] / sep)
    t = np.linspace(0, d[-1], n, endpoint=False)
    cc = np.vstack([c, c[:1]])
    return np.stack([np.interp(t, d, cc[:, i]) for i in (0, 1)], 1)


def guardar(nombre, c, tam, extra=None):
    os.makedirs(DATOS, exist_ok=True)
    pts = [[round(float(x), 4), round(float(-y), 4)] for x, y in c]
    d = {"puntos": pts, "tam": [round(float(t), 3) for t in tam], "largo_m": round(float(np.ptp(c[:, 1])), 3)}
    d.update(extra or {})
    with open(os.path.join(DATOS, nombre + ".json"), "w") as fo:
        json.dump(d, fo)
    print(f"[postura] {nombre}: {len(pts)} puntos, largo {d['largo_m']} m")


def dibujar(nombre, c, tam, fondo=None, lo=None, paso=None):
    from PIL import Image, ImageDraw
    E = 420
    a, b = c.min(0) - 0.1, c.max(0) + 0.1
    im = Image.new("RGB", tuple(((b - a) * E).astype(int)), "#3a3d30")
    dr = ImageDraw.Draw(im)
    i, s = 0, 0.0
    d = np.linalg.norm(np.roll(c, -1, 0) - c, axis=1)
    prox = 0.0
    for k in range(len(c)):
        s += d[k]
        if s >= prox:
            r = 0.027 * tam[k] * E
            x, y = (c[k] - a) * E
            y = im.height - y
            dr.ellipse((x - r, y - r, x + r, y + r), fill="white", outline="#202020")
            prox = s + 0.066 * tam[k]
    return im


def cercania(c, manos, desde, hasta):
    """0 lejos de la mano, 1 encima."""
    from scipy.spatial import cKDTree
    d, _ = cKDTree(np.concatenate([leer(m)[0][:, :2] for m in manos])).query(c)
    return np.clip((hasta - d) / (hasta - desde), 0, 1)


def una(nombre, alto=1.68, ancho=1.0):
    J, cuerpo, manos = cuerpo_simple(nombre, POSTURAS[nombre], alto, ancho)
    return J, [(o, CUERPO) for o in cuerpo] + [(o, MANO) for o in manos], manos


COMPUESTAS = ("matrimonial", "borroso")

if __name__ == "__main__":
    pedidas = [a for a in sys.argv[1:] if not a.startswith("--")] or \
        [n for n in POSTURAS if not n.startswith("matri_")] + list(COMPUESTAS)
    tiras = []
    for nombre in pedidas:
        limpiar()
        if nombre == "matrimonial":
            J, objs, manos = una("matri_grande", 1.86, 1.35)
            _, o2, m2 = una("matri_chico", 1.55, 0.9)
            objs += o2
            manos += m2
        else:
            J, objs, manos = una("jugador_lado" if nombre == "borroso" else nombre)
        f, lo, paso = silueta(objs)
        if nombre == "borroso":        # se mueve mucho: la misma silueta corrida varias veces
            from scipy.ndimage import rotate, shift, gaussian_filter
            f = np.pad(f, 60, constant_values=0.4)
            lo = lo - 60 * paso
            f = np.min([shift(rotate(f, a, reshape=False, order=1, cval=0.4), (dy, dx), order=1, cval=0.4)
                        for a, dy, dx in ((0, 0, 0), (7, 8, 12), (-7, -9, 6), (13, 3, -12))], 0)
            f = gaussian_filter(f, 5)
        c = remuestrear(contorno(f, lo, paso), 0.008)
        cerca = cercania(c, manos, 0.016, 0.05)
        tam = 1 - (0.60 if nombre == "mejor_lugar" else 0.5) * cerca
        if nombre == "borroso":
            rng = np.random.default_rng(4)
            c = c + rng.normal(size=c.shape) * 0.026
            tam = rng.uniform(0.45, 1.0, len(c))
        extra = {"cabeza": [round(float(J["craneo"][0]), 3), round(float(-J["craneo"][1]), 3)]}
        guardar(nombre, c, tam, extra)
        tiras.append(dibujar(nombre, c, tam))
        if nombre == "mejor_lugar":
            exportar("cuerpo_base")
            vista_previa("cuerpo_base_mejor_lugar", ((180, 89.9), (90, 25), (200, 45)), muestras=8)
    from PIL import Image
    im = Image.new("RGB", (sum(t.width for t in tiras) + 10 * len(tiras), max(t.height for t in tiras)), "#3a3d30")
    x = 0
    for t in tiras:
        im.paste(t, (x, 0)); x += t.width + 10
    im = im.resize((im.width // 2, im.height // 2), Image.LANCZOS)
    os.makedirs(VISTAS, exist_ok=True)
    im.save(os.path.join(VISTAS, "siluetas.png" if len(pedidas) > 1 else f"silueta_{pedidas[0]}.png"))
