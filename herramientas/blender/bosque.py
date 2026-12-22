"""Bosque de Oregón: abetos de tronco grueso, tronco caído, helechos, hojas, piedras."""
import sys, os
sys.path.insert(0, os.path.dirname(__file__))
from taller import *
from sdf import Campo


def mat_recorte(nombre, tex, color="#55602c"):
    m = material(nombre, color, 1.0)
    return m


def tronco(nombre, r0, alto, semilla, inclina=0.0, lados=36, anillos=46, raiz=0.55):
    rng = np.random.default_rng(semilla)
    vs, fs, cs, uvs = [], [], [], []
    fase = rng.uniform(0, 6.28, 6)
    for j in range(anillos + 1):
        t = (j / anillos) ** 1.7
        z = t * alto - 0.35
        r = r0 * (1 - 0.62 * t)
        pie = np.exp(-max(z, 0) / 0.42)
        for i in range(lados + 1):
            a = 2 * np.pi * (i % lados) / lados
            rug = 0.055 * np.sin(a * 9 + 1.6 * np.sin(z * 1.1 + fase[0]) + fase[1]) + 0.035 * np.sin(a * 17 + 2.2 * np.sin(z * 0.8 + fase[2]) + fase[3])
            rai = raiz * pie * max(0, np.sin(a * 2.5 + fase[4]) * 0.6 + 0.5) ** 1.5
            rr = r * (1 + rug) + r0 * rai
            vs.append((np.cos(a) * rr + inclina * z * z * 0.01, np.sin(a) * rr, z))
            cs.append(np.ones(3) * (0.72 + 0.28 * min(1, max(z, 0) / 0.8 + 0.2)) * (1 + 1.6 * min(0, rug)))
            uvs.append((i / lados * round(r0 * 7), z / 1.6))
    L = lados + 1
    for j in range(anillos):
        for i in range(lados):
            fs.append((j * L + i, j * L + i + 1, (j + 1) * L + i + 1, (j + 1) * L + i))
    return malla(nombre, vs, fs, material("corteza", "#8a7058", 1.0), np.clip(cs, 0, 1), np.array(uvs))


def ramas(nombre, r0, alto, desde, n, largo, semilla, inclina=0.0):
    """Ramas caídas: tiras curvas con la textura de rama_abeto (recorte por alfa)."""
    rng = np.random.default_rng(semilla + 50)
    vs, fs, cs, uvs = [], [], [], []
    for i in range(n):
        t = (i + rng.random()) / n
        z = desde + (alto - desde - 0.6) * t
        a = i * 2.399 + rng.normal() * 0.3
        L = largo * (1 - 0.72 * t) * rng.uniform(0.75, 1.15)
        W = L * 0.40
        d = v(np.cos(a), np.sin(a), 0)
        s = v(-d[1], d[0], 0)
        r = r0 * (1 - 0.62 * (z / alto) ** 0.6) * 0.8
        cae, sube = rng.uniform(0.25, 0.6), rng.uniform(-0.05, 0.28)
        b0 = len(vs)
        o = v(inclina * z * z * 0.01, 0, z)
        for k in range(5):
            q = k / 4
            p = o + d * (r + L * q * (1 - 0.12 * q)) + v(0, 0, L * (sube * q - cae * q * q))
            for sg in (-1, 0, 1):
                vs.append(p + s * sg * W * (0.35 + 0.65 * min(1, q * 2)) + v(0, 0, -abs(sg) * W * 0.28))
                cs.append(np.ones(3) * rng.uniform(0.75, 1.1) * (0.7 + 0.3 * q))
                uvs.append((0.5 + sg * 0.5, q))
        for k in range(4):
            for h in range(2):
                e = b0 + k * 3 + h
                fs.append((e, e + 1, e + 4, e + 3))
    return malla(nombre, vs, fs, mat_recorte("rama_abeto", "rama_abeto"), np.clip(cs, 0, 1), np.array(uvs))


def abeto(i, r0, alto, desde, n, largo, inclina):
    limpiar()
    tronco("tronco", r0, alto, i * 7 + 1, inclina)
    ramas("ramas", r0, alto, desde, n, largo, i * 7 + 1, inclina)
    p = Pieza()
    rng = np.random.default_rng(i)
    for k in range(9):         # ramas muertas, cortas, en la parte baja
        a, z = rng.random() * 6.28, rng.uniform(min(1.9, desde * 0.4), desde)
        d = v(np.cos(a), np.sin(a), rng.uniform(-0.3, 0.15))
        o = v(inclina * z * z * 0.01, 0, z)
        L = rng.uniform(0.35, 1.3)
        p.tubo([o + d * r0 * 0.6, o + d * (r0 + L * 0.5) + v(0, 0, -0.03), o + d * (r0 + L) + v(rng.normal() * 0.12, rng.normal() * 0.12, -0.12)], 0.022, "#5d4c3c", 5, 0.005)
    p.objeto("muertas", "rama_seca", 1.0)
    exportar(f"abeto_{i}")
    vista_previa(f"abeto_{i}", ((20, 5),), tam=420, muestras=6)


def caido():
    limpiar()
    rng = np.random.default_rng(3)
    vs, fs, cs, uvs = [], [], [], []
    N, L, largo, R = 34, 37, 7.0, 0.52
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


def planta():
    limpiar()
    # helecho espada
    rng = np.random.default_rng(2)
    vs, fs, cs, uvs = [], [], [], []
    for i in range(13):
        a = i * 2.399 + rng.normal() * 0.2
        L, W = rng.uniform(0.55, 0.95), 0.085
        d, s = v(np.cos(a), np.sin(a), 0), v(-np.sin(a), np.cos(a), 0)
        el = rng.uniform(0.75, 1.25)
        b0 = len(vs)
        p, ang = v(0, 0, 0) + d * 0.02, el
        for k in range(7):
            q = k / 6
            for sg in (-1, 0, 1):
                vs.append(p + s * sg * W + v(0, 0, -abs(sg) * 0.02))
                cs.append(np.ones(3) * (0.45 + 0.6 * q))
                uvs.append((0.5 + sg * 0.5, q))
            p = p + (d * np.cos(ang) + v(0, 0, np.sin(ang))) * L / 6
            ang -= 0.30 + 0.12 * q
        for k in range(6):
            for h in range(2):
                e = b0 + k * 3 + h
                fs.append((e, e + 1, e + 4, e + 3))
    malla("helecho", vs, fs, mat_recorte("helecho", "helecho"), np.clip(cs, 0, 1), np.array(uvs))
    # hojas sueltas de arce: cuatro variantes de la lámina
    for h in range(4):
        u0, v0 = (h % 2) * 0.5, 0.5 - (h // 2) * 0.5
        vs, uvs = [], []
        for j in range(4):
            for i in range(4):
                x, y = i / 3 - 0.5, j / 3 - 0.5
                vs.append((x * 0.13, y * 0.13, 0.055 * (x * x + y * y) * (1 if h % 2 else -0.6) + 0.02 * x * y + 0.004))
                uvs.append((u0 + (x + 0.5) * 0.5, v0 + (y + 0.5) * 0.5))
        fs = [(j * 4 + i, j * 4 + i + 1, (j + 1) * 4 + i + 1, (j + 1) * 4 + i) for j in range(3) for i in range(3)]
        malla(f"hoja_{h}", vs, fs, mat_recorte("hojas", "hojas"), np.ones((16, 3)), np.array(uvs))
    # mata de pasto
    vs, fs, uvs, cs = [], [], [], []
    for i in range(3):
        a = i * np.pi / 3
        d = v(np.cos(a), np.sin(a), 0) * 0.20
        b0 = len(vs)
        vs += [-d, d, d + v(0, 0, 0.36), -d + v(0, 0, 0.36)]
        uvs += [(0, 0), (1, 0), (1, 1), (0, 1)]
        cs += [np.ones(3) * 0.5] * 2 + [np.ones(3)] * 2
        fs.append((b0, b0 + 1, b0 + 2, b0 + 3))
    malla("pasto", vs, fs, mat_recorte("pasto", "pasto"), np.array(cs), np.array(uvs))
    # piedras
    for i, (rx, ry, rz) in enumerate(((0.30, 0.24, 0.17), (0.17, 0.14, 0.11), (0.55, 0.42, 0.34))):
        c = Campo(rx / 9, 0.05)
        c.elipsoide(v(0, 0, rz * 0.35), v(rx, ry, rz), color=srgb("#77736a"))
        c.deformar(lambda p, i=i, rx=rx: rx * 0.13 * ruido3(p, rx * 1.3, i + 4) + rx * 0.05 * ruido3(p, rx * 0.4, i))
        desde_campo(f"piedra_{i}", c, material("piedra", "#77736a", 0.95, vertice=True), 420, oclusion=0.3)
    # agujas y ramitas para apartar con la mano
    p = Pieza()
    for i in range(22):
        a, x, y = rng.random() * 6.28, *(rng.normal(size=2) * 0.03)
        l = rng.uniform(0.018, 0.038)
        d = v(np.cos(a), np.sin(a), rng.uniform(-0.1, 0.25)) * l
        o = v(x, y, 0.006 + rng.random() * 0.012)
        p.tubo([o - d, o + d], 0.0006, ["#8a6234", "#a57a42", "#6d4a28", "#59401f"][i % 4], 4)
    p.objeto("agujas", "agujas", 1.0)
    # tocón
    p = Pieza()
    p.torno([(0.36, -0.1, "#4a3828"), (0.27, 0.08, "#5a4634"), (0.235, 0.40, "#5a4634"), (0.23, 0.44, "#6a523a"), (0.225, 0.445, "#a07c4c"), (0.12, 0.452, "#b08a56"), (0.0001, 0.448, "#8a6538")], "#5a4634", 22, ruido=0.045, uv=(3, 0.7))
    p.objeto("tocon", "madera_rota", 1.0, suave=True)
    exportar("plantas")


if __name__ == "__main__":
    que = sys.argv[1]
    if que == "caido":
        caido()
    elif que == "plantas":
        planta()
    else:
        i = int(que)
        abeto(i, *[(0.52, 17, 5.2, 46, 3.6, 0.0), (0.40, 15, 4.2, 44, 3.0, 0.25), (0.68, 19, 7.0, 44, 4.2, -0.12), (0.17, 8.5, 1.5, 40, 1.9, 0.5)][i - 1])
