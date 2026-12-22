"""Matsutake, amanita y piña de pino: lo que hay debajo de los bultos.
Láminas de verdad (geometría), anillo entero o roto, y escamas."""
import sys, os
sys.path.insert(0, os.path.dirname(__file__))
from taller import *


def hongo(nombre, R, alto, r_pie, col_som, col_pie, escamas, anillo, volva=False, semilla=1, abre=0.35, tex="hongo_piel"):
    """Origen en el corte del pie. Láminas radiales hechas con lados alternados."""
    rng = np.random.default_rng(semilla)
    N = 132
    vs, cs, fs = [], [], []
    cs1, cs2, cp = srgb(col_som), srgb(escamas or col_som), srgb(col_pie)
    H = alto
    def anillo_v(fr, fz, fc):
        for i in range(N):
            a = 2 * np.pi * i / N
            r, z = fr(a, i), fz(a, i)
            vs.append(v(np.cos(a) * r, np.sin(a) * r, z))
            cs.append(fc(a, i, vs[-1]))
    curva = R * (0.72 - 0.34 * abre)
    borde = H - curva * 0.42
    f = rng.uniform(0, 6.28, 5)
    ond = lambda a: 1 + 0.045 * np.sin(a * 2 + f[0]) + 0.03 * np.sin(a * 3 + f[1])
    # pie
    for t in np.linspace(0, 1, 9):
        rr = r_pie * (0.62 + 0.55 * min(1, t * 2.6) if not volva else 1.35 - 0.45 * t)
        sucio = np.clip(1 - t * 5, 0, 1)
        def fc(a, i, p, t=t, sucio=sucio):
            c = cp * (0.94 + 0.06 * np.sin(a * 11 + t * 9))
            if escamas and t < 0.72:
                k = np.clip(ruido3(p[None], 0.012, semilla)[0] * 1.4 - 0.1, 0, 0.75)
                c = c * (1 - k) + cs2 * k
            return c * (1 - sucio * 0.72) + srgb("#4a3826") * sucio * 0.72
        anillo_v(lambda a, i, rr=rr: rr * (1 + 0.04 * np.sin(a * 3 + t * 4)), lambda a, i, t=t: t * (H - curva * 0.10), fc)
    n_pie = 9
    # láminas: del pie al borde, alternando hondo y saliente
    for t in np.linspace(0.02, 1, 7):
        rr = r_pie * 1.02 + (R * 0.955 - r_pie * 1.02) * t
        hondo = 0.16 * curva * np.sin(np.pi * min(1, t * 0.92 + 0.08)) + 0.0006
        base_z = H - curva * 0.10 + (borde - H + curva * 0.10) * t ** 1.5
        anillo_v(lambda a, i, rr=rr: rr * ond(a), lambda a, i, bz=base_z, h=hondo: bz + (h if i % 2 else -h * 0.15),
                 lambda a, i, p: cp * (0.42 if i % 2 else 0.98) * v(1, 0.955, 0.87))
    # borde enrollado y sombrero
    for k, (r, z) in enumerate([(0.985, -0.03), (1.0, 0.07)] + [(np.cos(q) ** 0.8, 0.07 + 0.93 * np.sin(q)) for q in np.linspace(0.16, 1.52, 12)]):
        def fc(a, i, p):
            c = cs1.copy()
            if escamas:
                q = v(np.cos(a), np.sin(a), 0)
                k2 = np.clip(1.25 * (z ** 0.7) - 0.18 + 0.65 * ruido3((p * v(1, 1, 1))[None], R * 0.35, semilla + 3)[0] + 0.25 * np.sin(a * 37 + 5 * z), 0, 1)
                c = c * (1 - k2) + cs2 * k2 * (0.85 + 0.15 * np.sin(a * 53))
            return c
        anillo_v(lambda a, i, r=r: R * r * ond(a), lambda a, i, z=z: borde + curva * 0.95 * z + R * 0.03 * np.sin(a * 2 + f[3]), fc)
    M = len(vs) // N
    for j in range(M - 1):
        for i in range(N):
            k = (i + 1) % N
            fs.append((j * N + i, j * N + k, (j + 1) * N + k, (j + 1) * N + i))
    vs.append(v(0, 0, borde + curva * 0.96)); cs.append(cs[-1])
    vs.append(v(0, 0, 0)); cs.append(srgb("#d8c8a8"))
    for i in range(N):
        k = (i + 1) % N
        fs.append(((M - 1) * N + i, (M - 1) * N + k, len(vs) - 2))
        fs.append((k, i, len(vs) - 1))
    ob = [malla(nombre, vs, fs, material(tex, "#ffffff", 0.6, vertice=True), np.clip(np.array(cs), 0, 1))]
    # anillo: falda entera, o jirones
    if anillo:
        p = Pieza()
        z0 = H * 0.70
        def falda(a0, a1, largo):
            def g(u, w):
                a = a0 + (a1 - a0) * u
                r = r_pie * (1.10 + 0.62 * w) + 0.0012 * np.sin(a * 13) * w
                return v(np.cos(a) * r, np.sin(a) * r, z0 - largo * w ** 1.4 * (1 + 0.12 * np.sin(a * 9)) + 0.002 * (1 - w))
            p.tela(g, max(4, int(48 * (a1 - a0) / 6.283)), 4, cp * v(0.97, 0.93, 0.84))
        if anillo == "entero":
            falda(0, 2 * np.pi, r_pie * 0.62)
        else:
            for a0, a1, l in ((0.2, 1.0, 0.9), (2.4, 2.8, 0.5), (4.0, 4.9, 1.1)):
                falda(a0, a1, r_pie * l)
        o = p.objeto(nombre + "_anillo", tex, 0.6, suave=True)
        aplicar(o, "SOLIDIFY", thickness=0.0012)
        ob.append(o)
    if volva:
        c = Campo(0.003, 0.006)
        c.elipsoide(v(0, 0, r_pie * 0.75), v(1.9, 1.9, 1.5) * r_pie, color=cp * 0.93)
        c.elipsoide(v(0, 0, r_pie * 2.4), v(1.6, 1.6, 1.3) * r_pie, modo="resta", color=None)
        c.deformar(lambda p: 0.0016 * np.sin(np.arctan2(p[:, 1], p[:, 0]) * 5 + p[:, 2] * 200))
        ob.append(desde_campo(nombre + "_volva", c, material(tex, "#ffffff", 0.6, vertice=True), 900))
    bpy.ops.object.select_all(action="DESELECT")
    for o in ob:
        o.select_set(True)
    bpy.context.view_layer.objects.active = ob[0]
    bpy.ops.object.join()
    return ob[0]


from sdf import Campo


def pina(nombre="pina"):
    p = Pieza()
    n = 92
    for i in range(n):
        t = i / n
        a = i * 2.39996
        z = 0.008 + 0.092 * t
        r = 0.026 * np.sin(np.pi * (0.16 + 0.80 * t)) ** 0.8
        d = v(np.cos(a), np.sin(a), 0)
        s = v(-d[1], d[0], 0)
        L, W = 0.019 * (1 - 0.45 * t), 0.0095 * (1 - 0.4 * t)
        o = d * r * 0.55 + v(0, 0, z)
        pt = d * (r + L * 0.75) + v(0, 0, z + L * (0.10 + 0.75 * t))
        up = unit(np.cross(s, pt - o))
        up = up if up[2] > 0 else -up
        q = [o - s * W * 0.5, o + s * W * 0.5, pt + s * W * 0.62 - (pt - o) * 0.22, pt, pt - s * W * 0.62 - (pt - o) * 0.22]
        col = srgb("#7a5432") * (0.75 + 0.35 * ((i * 7) % 5) / 5)
        b0 = [x - up * 0.0022 for x in q]
        c = np.array([col * 0.4, col * 0.4, col, col * 1.45, col])
        p._suma(q, [(0, 1, 2, 3, 4)] if np.cross(q[1] - q[0], q[2] - q[0]) @ up > 0 else [(4, 3, 2, 1, 0)], c)
        p._suma(b0, [(4, 3, 2, 1, 0)] if np.cross(q[1] - q[0], q[2] - q[0]) @ up > 0 else [(0, 1, 2, 3, 4)], c * 0.6)
        for k in range(1, 5):
            j = (k + 1) % 5
            f = [(0, 1, 2, 3)] if np.cross(q[1] - q[0], q[2] - q[0]) @ up > 0 else [(3, 2, 1, 0)]
            p._suma([b0[k], b0[j], q[j], q[k]], f, col * 0.9)
    p.torno([(0.0001, 0.0), (0.012, 0.004), (0.020, 0.03), (0.016, 0.07), (0.0001, 0.098)], "#3a2616", 12)
    return p.objeto(nombre, "pina", 0.9)


if __name__ == "__main__":
    limpiar()
    hongo("matsutake_a", 0.046, 0.098, 0.0175, "#efe6d2", "#fffaf0", "#8f6236", "entero", semilla=2)
    hongo("matsutake_b", 0.036, 0.082, 0.0160, "#efe6d2", "#fffaf0", "#94683c", "entero", semilla=5, abre=0.1)
    hongo("matsutake_roto", 0.054, 0.100, 0.0170, "#e8dcc4", "#fff6e8", "#85582f", "roto", semilla=9, abre=0.75)
    hongo("amanita", 0.043, 0.112, 0.0110, "#ffffff", "#ffffff", None, "entero", volva=True, semilla=7, abre=0.55)
    pina()
    exportar("hongos")
    for i, n in enumerate(("matsutake_a", "matsutake_b", "matsutake_roto", "amanita", "pina")):
        bpy.data.objects[n].location.x = (i - 2) * 0.12
    bpy.context.view_layer.update()
    vista_previa("hongos", ((10, 15), (10, -28)), tam=900, muestras=14)
