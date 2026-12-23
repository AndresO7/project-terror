"""Pasa cada contorno de datos/posturas a una imagen de distancia (el hueco que deja el cuerpo) y anota su caja en el .json.
También inventa las posturas que no son de nadie acostado: las rodillas de quien arropa."""
import glob, json, os
import numpy as np
from PIL import Image, ImageDraw
from scipy.ndimage import distance_transform_edt, gaussian_filter

RAIZ = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
DATOS, TEX = os.path.join(RAIZ, "datos", "posturas"), os.path.join(RAIZ, "materiales", "texturas")
W, H, MARGEN, ALCANCE = 96, 192, 0.16, 0.12


def ovalo(cx, cz, rx, rz, n=26, giro=0.0):
    a = np.linspace(0, 2 * np.pi, n, endpoint=False)
    x, z = np.cos(a) * rx, np.sin(a) * rz
    return np.stack([cx + x * np.cos(giro) - z * np.sin(giro), cz + x * np.sin(giro) + z * np.cos(giro)], 1)


def rodillas():
    """Dos rodillas y una mano: ahí se arrodilló alguien, dormido. La mano es la de la postura de siempre."""
    f = json.load(open(os.path.join(DATOS, "mejor_lugar.json")))
    p, t = np.array(f["puntos"]), np.array(f["tam"])
    chico = np.nonzero(t < 0.62)[0]                       # los puntos de la mano bajo la mejilla
    corte = np.split(chico, np.nonzero(np.diff(chico) > 3)[0] + 1)
    m = max(corte, key=len)
    mano = p[m] - p[m].mean(0)
    return [(ovalo(-0.15, 0.30, 0.085, 0.13, giro=0.15), 0.8), (ovalo(0.15, 0.28, 0.085, 0.13, giro=-0.15), 0.8), (mano + np.array([-0.34, -0.42]), 0.5)]


def hacer(nombre, partes, f):
    todo = np.concatenate([q for q, _ in partes])
    lo, hi = todo.min(0) - MARGEN, todo.max(0) + MARGEN
    im = Image.new("L", (W * 4, H * 4)); dr = ImageDraw.Draw(im)
    e = np.array([W * 4, H * 4]) / (hi - lo)
    for q, _ in partes:
        dr.polygon([tuple(v) for v in (q - lo) * e], fill=255)
    a = np.array(im) > 0
    paso = tuple(1 / e[::-1])
    d = distance_transform_edt(a, sampling=paso) - distance_transform_edt(~a, sampling=paso)
    d = gaussian_filter(d, 3)[2::4, 2::4]
    Image.fromarray(np.clip((0.5 + d / (2 * ALCANCE)) * 255, 0, 255).astype(np.uint8)).save(os.path.join(TEX, f"huella_{nombre}.png"))
    f["caja"] = [round(float(x), 3) for x in (*lo, *hi)]
    json.dump(f, open(os.path.join(DATOS, nombre + ".json"), "w"))


r = rodillas()
f = {"puntos": [[round(float(x), 4), round(float(z), 4)] for q, _ in r for x, z in q], "tam": [t for q, t in r for _ in q],
     "partes": list(np.cumsum([len(q) for q, _ in r]).tolist()), "largo_m": 0.9}
hacer("rodillas", r, f)
for ruta in glob.glob(os.path.join(DATOS, "*.json")):
    n = os.path.basename(ruta)[:-5]
    if n != "rodillas":
        g = json.load(open(ruta))
        hacer(n, [(np.array(g["puntos"]), 1)], g)
        print(n, len(g["puntos"]), g["caja"], "tam", min(g["tam"]), max(g["tam"]))
