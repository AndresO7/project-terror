"""Hongo blanco, 3 variantes: liso, tierno, un poco húmedo. Perfil girado con bmesh a mano."""
import sys, os
sys.path.insert(0, os.path.dirname(__file__))
import numpy as np
from comun import *
from sdf import ruido3

LADOS = 10


def hongo(nombre, sombrero, alto_pie, r_pie, curva, abre, semilla, inclina=0.0, lados=LADOS):
    """sombrero: radio. curva: alto del sombrero. abre: 0 botón cerrado, 1 abierto."""
    R, H = sombrero, alto_pie
    perfil = [(r_pie * 1.25, 0.0), (r_pie * 1.05, H * 0.35), (r_pie * 0.92, H * 0.8), (r_pie * 0.95, H * 0.97)]
    borde = H - curva * (0.55 if abre < 0.5 else 0.12)
    perfil += [(R * 0.86, borde + curva * 0.06), (R * 0.98, borde + curva * 0.06),
               (R, borde + curva * 0.22)]
    for t in (0.25, 0.5, 0.72, 0.9):
        a = t * np.pi / 2
        perfil.append((R * np.cos(a) ** 0.85, borde + curva * 0.22 + (curva * 0.95) * np.sin(a)))
    verts, caras = [], []
    for r, z in perfil:
        for i in range(lados):
            a = 2 * np.pi * i / lados
            verts.append((r * np.cos(a), r * np.sin(a), z))
    n = len(perfil)
    for j in range(n - 1):
        for i in range(lados):
            k = (i + 1) % lados
            caras.append((j * lados + i, j * lados + k, (j + 1) * lados + k, (j + 1) * lados + i))
    verts.append((0, 0, borde + curva * 1.19))
    t = len(verts) - 1
    for i in range(lados):
        caras.append(((n - 1) * lados + i, (n - 1) * lados + (i + 1) % lados, t))
    p = np.array(verts)
    d = ruido3(p, R * 2.2, semilla)[:, None]
    p[:, :2] *= 1 + 0.09 * d
    p[:, 2:] += d * R * 0.07 * (p[:, 2:] > H * 0.5)
    p[:, 0] += inclina * p[:, 2] ** 2 / max(H, 1e-6)
    lam = np.zeros(len(p))          # láminas y pie apenas más tibios
    lam[3 * lados:5 * lados] = 1
    c = np.array(srgb("#ffffff"))[None] * np.ones((len(p), 1))
    c *= 1 - lam[:, None] * np.array([0.22, 0.28, 0.36])
    c[:lados] *= 0.62
    ob = malla(nombre, p, caras, material("hongo_blanco", "#ffffff", 0.35, vertice=True), c)
    return ob


if __name__ == "__main__":
    limpiar()
    esp = [("hongo_blanco_a", 0.030, 0.040, 0.011, 0.024, 0.0, 3, 0.10),
           ("hongo_blanco_b", 0.024, 0.052, 0.010, 0.022, 0.0, 8, -0.22),
           ("hongo_blanco_c", 0.036, 0.034, 0.013, 0.022, 1.0, 14, 0.05)]
    for i, e in enumerate(esp):
        hongo(*e)
    exportar("hongo_blanco")
    for i, e in enumerate(esp):
        bpy.data.objects[e[0]].location.x = (i - 1) * 0.085
    bpy.context.view_layer.update()
    vista_previa("hongo_blanco", ((20, 25), (20, -12), (0, 80)), muestras=16)
