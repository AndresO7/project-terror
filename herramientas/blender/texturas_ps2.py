"""Texturas del entorno al estilo de PlayStation 2: 128 o 256 píxeles, paleta corta y el relieve pintado.
Uso: texturas_ps2.py [nombres...]   (sin nombres: todas). Las opacas se repiten sin costura."""
import sys
from texturas import *

LUZ = np.array([-0.55, -0.75])      # la luz pintada viene de arriba a la izquierda


def paleta(im, n):
    """Pocos colores, como las texturas de 8 bits de la época."""
    if im.mode == "RGBA":
        a = im.getchannel("A")
        q = im.convert("RGB").quantize(n, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB")
        q.putalpha(a)
        return q
    return im.quantize(n, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB")


def opaca(nombre, a, tam, colores=96, nitidez=70):
    im = a if isinstance(a, Image.Image) else Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))
    if im.size != tam:
        im = im.resize(tam, Image.LANCZOS)
    im = im.filter(ImageFilter.UnsharpMask(1.2, nitidez, 0))
    guarda(nombre, paleta(im, colores))


def recorte(nombre, im, tam, colores=64, umbral=118):
    """Alfa de sí o no, y el color de la orilla extendido hacia afuera para que no salga un filo oscuro."""
    im = im.resize(tam, Image.LANCZOS)
    a = np.array(im, float)
    m = a[..., 3] > umbral
    peso, col = m.astype(float), a[..., :3] * m[..., None]
    for s in (1.0, 2.5, 6.0, 16.0):
        w = gaussian_filter(peso, s)
        c = np.stack([gaussian_filter(col[..., i], s) for i in range(3)], -1) / np.maximum(w, 1e-4)[..., None]
        falta = (peso < 0.5) & (w > 0.02)
        a[..., :3][falta] = c[falta]
        peso = np.maximum(peso, falta)
        col = a[..., :3] * peso[..., None]
    a[..., :3][peso < 0.5] = a[..., :3][m].mean(0)
    a[..., 3] = m * 255
    guarda(nombre, paleta(Image.fromarray(np.clip(a, 0, 255).astype(np.uint8), "RGBA"), colores))


def celdas(an, al, cx, cy, semilla, estira=1.0):
    """Celdas periódicas (Worley): distancia al borde, número de celda. Para corteza, piedra y tierra."""
    rng = np.random.default_rng(semilla)
    py, px = np.meshgrid(np.arange(cy), np.arange(cx), indexing="ij")
    P = np.stack([(px + rng.uniform(0.1, 0.9, px.shape) + 0.5 * (py % 2)) / cx, (py + rng.uniform(0.1, 0.9, py.shape)) / cy], -1).reshape(-1, 2) % 1
    y, x = np.mgrid[0:al, 0:an]
    x, y = (x + 0.5) / an, (y + 0.5) / al
    d1, d2, quien = np.full(x.shape, 9.0), np.full(x.shape, 9.0), np.zeros(x.shape, int)
    for i, (a, b) in enumerate(P):
        dx = np.abs(x - a); dx = np.minimum(dx, 1 - dx) * cx
        dy = np.abs(y - b); dy = np.minimum(dy, 1 - dy) * cy * estira
        d = np.hypot(dx, dy)
        otro = d < d1
        d2 = np.where(otro, d1, np.minimum(d2, d))
        quien = np.where(otro, i, quien)
        d1 = np.where(otro, d, d1)
    return d2 - d1, quien, rng.random(len(P))


def relieve(h, fuerza):
    """Luz pintada: el lado que mira a la luz se aclara, el otro se oscurece."""
    dx = np.roll(h, -1, 1) - np.roll(h, 1, 1)
    dy = np.roll(h, -1, 0) - np.roll(h, 1, 0)
    return (-(dx * -LUZ[0] + dy * -LUZ[1])) * -fuerza


def corteza_de(nombre, claro, medio, hondo, cx, cy, surco, musgo_=0.0, semilla=1, liso=0.0):
    an, al = 512, 1024
    def tira(c, s, o=4):
        return zoom(ruido(512, c, s, o), (2, 1), order=1)
    borde, quien, tono = celdas(an, al, cx, cy, semilla, 0.42)
    x = np.arange(an)
    tuerce = (tira(3, semilla + 3) - 0.5) * 46
    filas = np.arange(al)[:, None]
    idx = (x[None] + tuerce).astype(int) % an
    borde, quien = borde[filas, idx], quien[filas, idx]
    fibra = zoom(ruido(512, 5, semilla + 5, 4, ax=9), (2, 1), order=1)
    h = np.clip(borde / surco, 0, 1) ** 0.6
    h = h * (1 - liso) + liso * (0.6 + 0.4 * fibra)
    h2 = gaussian_filter(h + fibra * 0.35, 2.0, mode="wrap")
    c = hexa(hondo) + (hexa(medio) - hexa(hondo)) * np.clip(h * 1.5, 0, 1)[..., None]
    c = c + (hexa(claro) - hexa(medio)) * (np.clip(h * 1.3 - 0.45, 0, 1) * (0.35 + 0.65 * fibra))[..., None]
    c *= (0.80 + 0.36 * tono[quien])[..., None]
    c *= (1 + np.clip(relieve(h2, 5.0), -0.45, 0.55))[..., None]
    if musgo_:
        m = np.clip((tira(3, semilla + 9, 5) - (1 - musgo_)) * 5, 0, 1)[..., None]
        v = hexa("#46521f") + (hexa("#8a9040") - hexa("#46521f")) * tira(26, semilla + 11, 3)[..., None]
        c = c * (1 - m * 0.85) + v * m * 0.85
    opaca(nombre, c, (128, 256), 64)


def cortezas():
    corteza_de("corteza", "#a08a70", "#6e5a48", "#231a16", 6, 4, 0.42, 0.34, 2)
    corteza_de("corteza_pino", "#c08a5c", "#8e5a3a", "#2e1c15", 5, 6, 0.26, 0.10, 5)
    corteza_de("corteza_arce", "#7d7564", "#5b5446", "#2c2822", 4, 3, 0.8, 0.42, 8, liso=0.75)
    corteza_de("corteza_seca", "#8d8069", "#695d4c", "#2c2620", 7, 2, 0.30, 0.08, 11, liso=0.35)


def quemadas():
    corteza_de("corteza_quemada", "#5d5750", "#2b2725", "#0c0a0a", 6, 5, 0.34, 0.0, 17)


def ceniza():
    """Suelo de incendio: ceniza clara en manchas, carbón, agujas quemadas y algún brote."""
    n = 1024
    rng = np.random.default_rng(23)
    a, b = ruido(n, 4, 31, 5), ruido(n, 18, 32, 4)
    c = hexa("#1d1a19") + (hexa("#4a4643") - hexa("#1d1a19")) * np.clip((a * 0.75 + b * 0.35 - 0.36) * 2.2, 0, 1)[..., None]
    c *= (1 + np.clip(relieve(gaussian_filter(b, 1.5, mode="wrap"), 9.0), -0.3, 0.35))[..., None]
    im = Image.fromarray(np.clip(c, 0, 255).astype(np.uint8)); d = ImageDraw.Draw(im)
    def en(f):                       # repetido en los bordes para que no haya costura
        for dx in (-n, 0, n):
            for dy in (-n, 0, n):
                f(dx, dy)
    for i in range(1500):
        x, y, g, L = rng.random() * n, rng.random() * n, rng.random() * 6.28, rng.uniform(10, 34)
        col = tuple(int(q) for q in hexa(["#0f0d0c", "#3b2c22", "#6b655e", "#5a3a24"][i % 4]) * rng.uniform(0.8, 1.15))
        en(lambda dx, dy: d.line((x + dx, y + dy, x + dx + np.cos(g) * L, y + dy + np.sin(g) * L), fill=col, width=3))
    for i in range(170):             # carbones
        x, y, r = rng.random() * n, rng.random() * n, rng.uniform(6, 17)
        P = [(np.cos(q) * r * rng.uniform(0.6, 1.1), np.sin(q) * r * rng.uniform(0.6, 1.1)) for q in np.linspace(0, 5.6, 6)]
        en(lambda dx, dy: (d.polygon([(x + p + dx + 4, y + q + dy + 5) for p, q in P], fill=(18, 15, 14)), d.polygon([(x + p + dx, y + q + dy) for p, q in P], fill=(30, 27, 26)),
                           d.line((x + dx - r * 0.5, y + dy - r * 0.4, x + dx + r * 0.3, y + dy - r * 0.5), fill=(84, 79, 75), width=2)))
    for i in range(26):              # brotes: el bosque ya está volviendo
        x, y = rng.random() * n, rng.random() * n
        for k in range(5):
            g = -1.57 + rng.normal() * 0.8; L = rng.uniform(9, 20)
            en(lambda dx, dy: d.line((x + dx, y + dy, x + dx + np.cos(g) * L, y + dy + np.sin(g) * L), fill=(92, 100, 52), width=3))
    opaca("ceniza", im, (256, 256), 64)


def granito():
    """Roca de la cresta: grietas largas, vetas y líquenes."""
    n = 512
    borde, quien, tono = celdas(n, n, 2, 2, 41, 1.9)
    tuerce = ((ruido(n, 4, 47, 4) - 0.5) * 90).astype(int)       # grietas torcidas, no adoquines
    fy, fx = np.mgrid[0:n, 0:n]
    borde, quien = borde[(fy + tuerce) % n, (fx + tuerce.T) % n], quien[(fy + tuerce) % n, (fx + tuerce.T) % n]
    a, b = ruido(n, 5, 42, 5), ruido(n, 30, 43, 3)
    h = np.clip(borde / 0.045, 0, 1) ** 0.5
    c = hexa("#302e2d") + (hexa("#777269") - hexa("#302e2d")) * np.clip(0.25 + 0.55 * a + 0.30 * b, 0, 1)[..., None]
    c *= (0.86 + 0.24 * tono[quien])[..., None] * (0.62 + 0.38 * h)[..., None]
    c *= (1 + np.clip(relieve(gaussian_filter(h * 0.5 + b * 0.5 + a * 1.5, 1.4, mode="wrap"), 7.0), -0.45, 0.5))[..., None]
    q = np.clip((ruido(n, 9, 44, 4) - 0.62) * 9, 0, 1)[..., None]
    c = c * (1 - q * 0.55) + hexa("#6f6d47") * q * 0.55
    opaca("granito", c, (256, 256), 64)


def hoja_arce(d, cx, cy, R, giro, c, rng, nervio=0.55):
    lob = [(-2.35, 0.55), (-1.95, 0.42), (-1.62, 0.88), (-1.2, 0.46), (-0.86, 0.95), (-0.55, 0.52), (-0.2, 0.62), (0.0, 1.02), (0.2, 0.62),
           (0.55, 0.52), (0.86, 0.95), (1.2, 0.46), (1.62, 0.88), (1.95, 0.42), (2.35, 0.55), (3.14, 0.18)]
    pts = [(cx + np.sin(a + giro) * R * r * rng.uniform(0.92, 1.05), cy - np.cos(a + giro) * R * r) for a, r in lob]
    d.polygon(pts, fill=tuple(np.clip(c, 0, 255).astype(int)))
    w = max(1, int(R * 0.05))
    for a, r in lob:
        if r > 0.8:
            d.line((cx, cy, cx + np.sin(a + giro) * R * r * 0.88, cy - np.cos(a + giro) * R * r * 0.88), fill=tuple((c * nervio).astype(int)), width=w)


OTONO = [hexa(c) for c in ("#c07a2c", "#a8541f", "#d09a3e", "#8a3a1c", "#7a5226", "#b8652a")]


def suelo():
    """Hojarasca de bosque: tierra oscura, agujas largas, ramitas y hojas de arce, con la sombra de cada cosa pintada debajo."""
    n = 1024
    rng = np.random.default_rng(5)
    base = ruido(n, 5, 1)[..., None] * (hexa("#5a4028") - hexa("#241a14")) + hexa("#241a14")
    im = Image.fromarray(base.astype(np.uint8)); dr = ImageDraw.Draw(im)
    tonos = [hexa(c) for c in ("#8a6234", "#a57a42", "#6d4a28", "#59401f", "#b08a50", "#4a3420", "#7a6a3a")]
    def copias(x, y, r):
        for ox in (-n, 0, n):
            for oy in (-n, 0, n):
                if -r < x + ox < n + r and -r < y + oy < n + r:
                    yield x + ox, y + oy
    for i in range(6200):
        x, y = rng.random(2) * n; a = rng.random() * np.pi; L = rng.uniform(12, 38); w = int(rng.integers(2, 5))
        c = tonos[rng.integers(7)] * (0.55 + 0.6 * i / 6200) * rng.uniform(0.85, 1.1)
        for X, Y in copias(x, y, 60):
            dr.line((X + 2, Y + 3, X + 2 + np.cos(a) * L, Y + 3 + np.sin(a) * L), fill=(28, 20, 15), width=w)
            dr.line((X, Y, X + np.cos(a) * L, Y + np.sin(a) * L), fill=tuple(c.clip(0, 255).astype(int)), width=w)
    for i in range(16):       # ramitas
        x, y = rng.random(2) * n; a = rng.random() * 6.28; L = rng.uniform(90, 200)
        for X, Y in copias(x, y, 220):
            q = [(X, Y), (X + np.cos(a) * L * .5, Y + np.sin(a) * L * .5), (X + np.cos(a + .3) * L, Y + np.sin(a + .3) * L)]
            dr.line([(p + 5, r + 7) for p, r in q], fill=(24, 17, 13), width=11)
            dr.line(q, fill=(96, 76, 56), width=10)
            dr.line([(p - 2, r - 2) for p, r in q], fill=(138, 114, 86), width=4)
    for i in range(46):
        x, y = rng.random(2) * n; R = rng.uniform(30, 62); g = rng.random() * 6.28
        c = OTONO[rng.integers(6)] * rng.uniform(0.55, 0.92)
        st = rng.integers(1 << 30)
        for X, Y in copias(x, y, 80):
            hoja_arce(dr, X + 6, Y + 8, R, g, hexa("#1c1410"), np.random.default_rng(st))
            hoja_arce(dr, X, Y, R, g, c, np.random.default_rng(st), 0.62)
    opaca("suelo", im, (256, 256), 128)


def musgo():
    """Cojín de musgo: penachos chicos y suaves, no adoquines."""
    n = 512
    a, b = ruido(n, 7, 3, 4), ruido(n, 44, 9, 3)
    borde, q, t = celdas(n, n, 30, 30, 3)
    h = a * 0.55 + b * 0.35 + np.clip(borde * 1.2, 0, 1) * 0.22
    c = hexa("#262f14") + (hexa("#77803a") - hexa("#262f14")) * np.clip(h * 1.15 - 0.12, 0, 1)[..., None]
    c *= (0.88 + 0.24 * t[q])[..., None] * (1 + np.clip(relieve(gaussian_filter(h, 2.4, mode="wrap"), 5.5), -0.4, 0.5))[..., None]
    c += (ruido(n, 70, 4, 2) > 0.84)[..., None] * np.array([40, 34, 8])
    opaca("musgo", c, (128, 128), 48)


def tierra():
    """Barro pisado del sendero y del campamento."""
    n = 512
    g, f = ruido(n, 4, 7), ruido(n, 30, 8, 4)
    borde, q, t = celdas(n, n, 9, 9, 6)
    c = hexa("#4a3a2a") + (hexa("#86694a") - hexa("#4a3a2a")) * (g * 0.5 + f * 0.5)[..., None]
    pied = np.clip((t[q] - 0.72) * 9, 0, 1) * np.clip(borde * 2.4 - 0.35, 0, 1)
    c = c * (1 - 0.7 * pied[..., None]) + hexa("#8d8474") * 0.7 * pied[..., None]
    h = f + pied * 0.9
    c *= (1 + np.clip(relieve(gaussian_filter(h, 2, mode="wrap"), 3), -0.4, 0.4))[..., None]
    opaca("tierra", c, (128, 128), 48)


def asfalto():
    """Asfalto viejo: grano, parches y grietas. El alfa del shader decide dónde está mojado."""
    n = 1024
    f, g = ruido(n, 120, 3, 2), ruido(n, 4, 4, 5)
    c = hexa("#33343a") + (hexa("#5c5b58") - hexa("#33343a")) * (f * 0.55 + g * 0.45)[..., None]
    borde, q, t = celdas(n, n, 4, 4, 12)
    tuerce = ((ruido(n, 9, 5, 4) - 0.5) * 70).astype(int)
    y, x = np.mgrid[0:n, 0:n]
    b2 = borde[(y + tuerce) % n, (x + tuerce.T) % n]
    grieta = np.clip(1 - b2 / 0.035, 0, 1) * (ruido(n, 3, 15) > 0.42)
    c *= (1 - 0.75 * gaussian_filter(grieta, 1.2, mode="wrap"))[..., None]
    opaca("asfalto", c, (256, 256), 48)


def piedra():
    n = 512
    borde, q, t = celdas(n, n, 5, 5, 4)
    f = ruido(n, 8, 2, 6)
    h = f * 0.8 + np.clip(borde * 3, 0, 1) * 0.35
    c = hexa("#45433e") + (hexa("#9a9484") - hexa("#45433e")) * np.clip(h, 0, 1)[..., None]
    c *= (1 + np.clip(relieve(gaussian_filter(h, 2, mode="wrap"), 4), -0.45, 0.5))[..., None]
    m = np.clip((ruido(n, 6, 22, 5) - 0.66) * 6, 0, 1)[..., None]
    c = c * (1 - 0.7 * m) + hexa("#a3a07c") * 0.7 * m       # liquen
    opaca("piedra", c, (128, 128), 48)


# ---------------------------------------------------------------- follaje
def lienzo(an, al, S=4):
    im = Image.new("RGBA", (an * S, al * S), (40, 50, 28, 0))
    return im, ImageDraw.Draw(im), S


def pluma(d, x, y, a, L, S, tonos, rng, densidad=1.0, aguja=9.0, grosor=2.2, tallo="#3d2f22"):
    """Una ramita con agujas a los dos lados: oscuras debajo, claras en la punta."""
    n = max(3, int(L / (2.4 * S) * densidad))
    pts = []
    for i in range(n + 1):
        t = i / n
        pts.append((x + np.cos(a) * L * t, y - np.sin(a) * L * t + 0.10 * L * t * t))
    d.line(pts, fill=tallo, width=max(1, int(1.6 * S)))
    for capa in range(3):
        for i, (px, py) in enumerate(pts):
            t = i / n
            for sg in (-1, 1):
                b = a + sg * rng.uniform(0.55, 1.15)
                l = aguja * S * (1 - 0.35 * t) * rng.uniform(0.7, 1.1) * (1.1, 1.0, 0.75)[capa]
                k = min(len(tonos) - 1, capa + (1 if t > 0.65 and rng.random() < 0.6 else 0))
                c = tonos[k] * rng.uniform(0.86, 1.12)
                o = (1.5 * S, 0, -0.8 * S)[capa]
                d.line((px, py + o, px + np.cos(b) * l, py + o - np.sin(b) * l), fill=tuple(c.clip(0, 255).astype(int)), width=int(grosor * S))


def rama_abeto():
    """Rama de abeto de Douglas: base abajo al centro, ramitas que cuelgan, con huecos por donde pasa el cielo."""
    rng = np.random.default_rng(9)
    im, d, S = lienzo(256, 256)
    T = [hexa(c) for c in ("#1a2314", "#2f3d1f", "#4c5a2c", "#74803f")]
    eje = [((128 + 9 * np.sin(t * 4.2)) * S, (254 - 226 * t) * S) for t in np.linspace(0, 1, 34)]
    d.line(eje, fill="#3d2f24", width=4 * S)
    for i, (x, y) in enumerate(eje[2:-1]):
        t = (i + 2) / 33
        for sg in (-1, 1):
            if rng.random() < 0.34:
                continue
            L = 116 * S * (np.sin(np.pi * min(1, 0.20 + 0.82 * t)) ** 0.9) * rng.uniform(0.45, 1.10)
            a = np.pi / 2 - sg * rng.uniform(0.70, 1.35) * (1 - 0.35 * t)
            pluma(d, x, y, a, L, S, T, rng, 0.85, 8.0)
            for f in (0.30, 0.52, 0.72):
                if L > 46 * S and rng.random() < 0.75:
                    s2 = rng.choice([-1, 1])
                    pluma(d, x + np.cos(a) * L * f, y - np.sin(a) * L * f + 0.1 * L * f * f, a + s2 * rng.uniform(0.5, 0.9), L * rng.uniform(0.22, 0.42), S, T, rng, 0.85, 7.0)
    pluma(d, *eje[-3], np.pi / 2 + 0.1, 26 * S, S, T, rng)
    recorte("rama_abeto", im, (256, 256))


def rama_pino():
    """Pino: ramas torcidas con almohadones de agujas largas."""
    rng = np.random.default_rng(4)
    im, d, S = lienzo(256, 256)
    T = [hexa(c) for c in ("#20291a", "#38442399"[:7], "#59632f", "#828a4a")]
    ramas = [((128, 255), (118, 190)), ((118, 190), (134, 124)), ((134, 124), (124, 62)),
             ((119, 196), (56, 150)), ((56, 150), (34, 112)), ((121, 180), (192, 140)), ((192, 140), (222, 100)), ((132, 128), (72, 84)), ((130, 108), (184, 62)), ((160, 158), (176, 112))]
    for (x0, y0), (x1, y1) in ramas:
        d.line((x0 * S, y0 * S, x1 * S, y1 * S), fill="#4f3a2c", width=4 * S)
    focos = [(x0 + (x1 - x0) * f, y0 + (y1 - y0) * f, np.arctan2(y0 - y1, x1 - x0)) for (x0, y0), (x1, y1) in ramas[2:] for f in (0.45, 0.75, 1.0)]
    focos.sort(key=lambda q: -q[1])
    for x, y, a in focos:
        for m in range(3):
            X, Y = x + rng.normal() * 9, y + rng.normal() * 7
            for i in range(44):
                capa = min(3, int(i / 13 + rng.random() * 0.8))
                b = a + rng.normal() * 0.85
                l = rng.uniform(11, 24)
                ox, oy = rng.normal() * 5, rng.normal() * 4
                c = T[capa] * rng.uniform(0.85, 1.12)
                d.line(((X + ox) * S, (Y + oy) * S, (X + ox + np.cos(b) * l) * S, (Y + oy - np.sin(b) * l) * S), fill=tuple(c.clip(0, 255).astype(int)), width=int(1.8 * S))
    recorte("rama_pino", im, (256, 256))


def rama_arce():
    """Arce enredadera en octubre: ramitas finas y hojas a medio caer."""
    rng = np.random.default_rng(7)
    im, d, S = lienzo(256, 256)
    puntas = []
    def ram(x, y, a, L, w, prof):
        X, Y = x + np.cos(a) * L, y - np.sin(a) * L
        d.line((x, y, X, Y), fill="#4e4036", width=max(S, int(w * S)))
        puntas.append((X, Y)); puntas.append(((x + X) / 2, (y + Y) / 2))
        if prof < 4:
            for sg in (-1, 1):
                if rng.random() < 0.92:
                    ram(X, Y, a + sg * rng.uniform(0.25, 0.75), L * rng.uniform(0.68, 0.86), w * 0.65, prof + 1)
    ram(128 * S, 255 * S, np.pi / 2, 70 * S, 4, 0)
    todo = [(p[0] + rng.normal() * 9 * S, p[1] + rng.normal() * 9 * S) for p in puntas for _ in range(2)]
    todo.sort(key=lambda q: q[1])
    for i, (x, y) in enumerate(todo):
        if y > 215 * S or rng.random() < 0.18:
            continue
        c = OTONO[rng.integers(6)] * rng.uniform(0.75, 1.15)
        g = np.pi + rng.normal() * 0.8
        R = rng.uniform(10, 17) * S
        hoja_arce(d, x + 2 * S, y + 3 * S, R, g, c * 0.45, np.random.default_rng(i))
        hoja_arce(d, x, y, R, g, c, np.random.default_rng(i))
    recorte("rama_arce", im, (256, 256))


def ramas_secas():
    rng = np.random.default_rng(12)
    im, d, S = lienzo(128, 256)
    def ram(x, y, a, L, w, prof):
        n = 4
        for i in range(n):
            a += rng.normal() * 0.13 + (np.pi / 2 - a) * (0.35 if prof == 0 else 0)
            X, Y = x + np.cos(a) * L / n, y - np.sin(a) * L / n
            ww = max(S, int(w * S * (1 - 0.15 * i)))
            d.line((x, y, X, Y), fill="#3a2e26", width=ww + S)
            d.line((x - S * .5, y - S * .5, X - S * .5, Y - S * .5), fill="#7c6b58", width=max(1, ww // 2))
            x, y = X, Y
            if prof < 3 and rng.random() < 0.85:
                for sg in ((-1, 1) if prof == 0 else (rng.choice([-1, 1]),)):
                    ram(x, y, a + sg * rng.uniform(0.45, 0.95), min(L * rng.uniform(0.26, 0.45), 62 * S), w * 0.55, prof + 1)
    ram(64 * S, 255 * S, np.pi / 2, 238 * S, 5, 0)
    recorte("rama_seca", im, (128, 256), umbral=90)


def arandano():
    """Arbusto bajo de octubre: hojas chicas rojas y verdes."""
    rng = np.random.default_rng(21)
    im, d, S = lienzo(256, 256)
    C = [hexa(c) for c in ("#8a3420", "#b0522a", "#6e2a1e", "#6b6a30", "#8c7a34", "#4d5426")]
    tallos = []
    for i in range(17):
        x, a = 128 + rng.normal() * 22, np.pi / 2 + rng.normal() * 0.50
        L = rng.uniform(120, 225)
        q = [(x * S, 256 * S)]
        for k in range(1, 7):
            q.append(((x + np.cos(a) * L * k / 6 + rng.normal() * 2.5) * S, (256 - np.sin(a) * L * k / 6) * S))
        d.line(q, fill="#4a3428", width=2 * S)
        tallos.append(q)
    hojas = [(q[k][0] + rng.normal() * 11 * S, q[k][1] + rng.normal() * 9 * S) for q in tallos for k in range(1, 7) for _ in range(6)]
    hojas.sort(key=lambda h: h[1])
    for x, y in hojas:
        a, r = rng.random() * 6.28, rng.uniform(4.5, 7.5) * S
        c = C[rng.integers(6)] * rng.uniform(0.7, 1.2) * (1.15 - 0.55 * y / (256 * S))
        e = np.array([np.cos(a), np.sin(a)]) * r; f = np.array([-np.sin(a), np.cos(a)]) * r * 0.55
        o = np.array([x, y])
        for desv, k in ((2 * S, 0.45), (0, 1.0)):
            q = [tuple(o + desv + e), tuple(o + desv + f), tuple(o + desv - e), tuple(o + desv - f)]
            d.polygon(q, fill=tuple((c * k).clip(0, 255).astype(int)))
    recorte("arandano", im, (128, 128))


def helecho():
    rng = np.random.default_rng(3)
    im, d, S = lienzo(128, 512, 4)
    for i in range(34):
        t = i / 34; y = (506 - 496 * t) * S; L = 60 * S * np.sin(np.pi * min(1, 0.16 + t * 0.90)) ** 0.7
        for sg in (-1, 1):
            c = (hexa("#3c4c1c") * (1 - t) + hexa("#7c8a3c") * t) * rng.uniform(0.8, 1.15)
            if rng.random() < 0.10:
                c = hexa("#8a6a2e")
            x0 = 64 * S; ex, ey = x0 + sg * L, y - 14 * S - L * 0.16; w = 6.6 * S
            q = [(x0, y - w * .6), (x0 + sg * L * 0.5, (y + ey) / 2 - w), (ex, ey), (x0 + sg * L * 0.55, (y + ey) / 2 + w * 0.8), (x0, y + w * .6)]
            d.polygon([(a, b + 3 * S) for a, b in q], fill=tuple((c * 0.45).astype(int)))
            d.polygon(q, fill=tuple(c.clip(0, 255).astype(int)))
            d.line((x0, y, ex, ey), fill=tuple((c * 0.62).clip(0, 255).astype(int)), width=S)
    d.line((64 * S, 511 * S, 64 * S, 10 * S), fill="#6a5a30", width=3 * S)
    recorte("helecho", im, (64, 256), 48)


def pastos():
    for nombre, semilla, n, base_, punta, alto, abre in (("pasto", 1, 62, "#3c4420", "#96944a", 0.92, 0.26), ("pasto_seco", 2, 46, "#5a4626", "#c0a465", 0.98, 0.32), ("junco", 6, 26, "#36401e", "#9a8d4c", 1.0, 0.12)):
        rng = np.random.default_rng(semilla)
        im, d, S = lienzo(128, 128, 8)
        for i in range(n):
            x = rng.normal(64, 20 if nombre != "junco" else 26); a = rng.normal(0, abre) + (x - 64) * 0.006
            L = rng.uniform(0.45, alto) * 126 * (0.7 if i < n * 0.4 else 1)
            k = 7
            pts = [(x + np.sin(a * (1 + 0.9 * t)) * L * t, 128 - np.cos(a * (1 + 0.9 * t)) * L * t) for t in np.linspace(0, 1, k)]
            f = rng.uniform(0.6, 1.1)
            for j in range(k - 1):
                t = j / (k - 1)
                c = (hexa(base_) * (1 - t) + hexa(punta) * t) * f
                w = (2.6 if nombre != "junco" else 3.4) * (1 - t * 0.75)
                d.line((pts[j][0] * S, pts[j][1] * S, pts[j + 1][0] * S, pts[j + 1][1] * S), fill=tuple(c.clip(0, 255).astype(int)), width=int(w * S))
        recorte(nombre, im, (64, 64) if nombre == "pasto" else (64, 64), 32, 96)


def hojas():
    """Cuatro hojas de arce en una lámina, y una mancha de hojarasca para el suelo."""
    rng = np.random.default_rng(9)
    im, d, S = lienzo(256, 256)
    for j, (cx, cy) in enumerate(((64, 64), (192, 64), (64, 192), (192, 192))):
        hoja_arce(d, cx * S, (cy + 8) * S, 56 * S, 0, OTONO[(0, 1, 2, 4)[j]], rng)
        d.line((cx * S, (cy + 8) * S, (cx + 3) * S, (cy + 44) * S), fill=(90, 56, 28), width=3 * S)
    recorte("hojas", im, (128, 128), 48)
    im, d, S = lienzo(256, 256)
    for i in range(520):
        r, a = 118 * np.sqrt(rng.random()), rng.random() * 6.28
        x, y, g, L = (128 + np.cos(a) * r) * S, (128 + np.sin(a) * r) * S, rng.random() * 3.14, rng.uniform(5, 12) * S
        c = hexa(("#8a6234", "#a57a42", "#6d4a28", "#59401f")[rng.integers(4)])
        d.line((x, y, x + np.cos(g) * L, y + np.sin(g) * L), fill=tuple(c.astype(int)), width=int(1.8 * S))
    for i in range(44):
        r, a = 108 * np.sqrt(rng.random()), rng.random() * 6.28
        x, y, R, g = (128 + np.cos(a) * r) * S, (128 + np.sin(a) * r) * S, rng.uniform(10, 18) * S, rng.random() * 6.28
        c = OTONO[rng.integers(6)] * rng.uniform(0.6, 1.05)
        hoja_arce(d, x + 2 * S, y + 2 * S, R, g, c * 0.35, np.random.default_rng(i))
        hoja_arce(d, x, y, R, g, c, np.random.default_rng(i))
    recorte("hojarasca", im, (128, 128), 48, 100)


def lejos():
    """Bosque de fondo: dos hileras de siluetas que se repiten a lo ancho. Rojo: cuánta niebla."""
    rng = np.random.default_rng(31)
    an, al, S = 512, 128, 4
    im = Image.new("RGBA", (an * S, al * S), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    for fila, (n, h0, h1, tono) in enumerate(((46, 62, 112, 150), (34, 44, 96, 70))):
        for i in range(n):
            x = (i + rng.uniform(-0.4, 0.4)) * an / n; h = rng.uniform(h0, h1); w = h * rng.uniform(0.13, 0.20)
            t = int(tono + rng.integers(-14, 14))
            for ox in (-an, 0, an):
                X = x + ox
                d.line((X * S, al * S, X * S, (al - h) * S), fill=(t, t, t, 255), width=int(1.6 * S))
                k = int(h / 3.2); st = np.random.default_rng(i * 7 + fila)
                for j in range(k):
                    q = j / k; y = al - h + h * 0.86 * q
                    ll = w * (0.10 + 0.9 * q ** 0.8) * st.uniform(0.55, 1.15); lr = w * (0.10 + 0.9 * q ** 0.8) * st.uniform(0.55, 1.15)
                    d.polygon([((X - ll) * S, (y + 4.5) * S), (X * S, (y - 2) * S), ((X + lr) * S, (y + 4.5) * S), (X * S, (y + 3.2) * S)], fill=(t, t, t, 255))
        d.rectangle((0, (al - 10 + fila * 3) * S, an * S, al * S), fill=(tono, tono, tono, 255))
    im = im.resize((an, al), Image.LANCZOS)
    a = np.array(im); a[..., 3] = (a[..., 3] > 110) * 255
    guarda("bosque_lejos", Image.fromarray(a, "RGBA"))


def nubes():
    """Capas de nubes bajas para el cielo. Se repite a lo ancho y a lo alto."""
    n = 256
    a = np.clip((ruido(n, 3, 3, 6, ax=0.67) - 0.40) * 1.9, 0, 1)
    b = np.clip((ruido(n, 6, 8, 5, ax=0.5) - 0.45) * 1.8, 0, 1)
    guarda("nubes", np.stack([a * 255, b * 255, ruido(n, 40, 2, 2) * 255], -1))


# ---------------------------------------------------------------- casas y carretera
def _manchas(c, n, color, semilla, cel, corte, dura=5, cuanto=0.8, ax=1.0):
    m = np.clip((ruido(n, cel, semilla, 5, ax=ax) - corte) * dura, 0, 1)[..., None] * cuanto
    return c * (1 - m) + hexa(color) * m


def tablas_de(nombre, pintura, sombra, madera_, semilla, filas=8, pelado=0.60, vertical=False):
    """Tablas traslapadas, pintura que se levanta y chorreras."""
    n = 512
    y, x = np.mgrid[0:n, 0:n]
    q = (y / n * filas) % 1
    f = ruido(n, 4, semilla, 4, ax=0.25)
    fibra = ruido(n, 60, semilla + 1, 3, ax=0.06)
    c = hexa(sombra) + (hexa(pintura) - hexa(sombra)) * (0.45 + 0.40 * f + 0.15 * fibra)[..., None]
    rng = np.random.default_rng(semilla)
    tono = rng.uniform(0.86, 1.08, filas)[(y * filas // n)]
    c = c * tono[..., None]
    m = np.clip((ruido(n, 7, semilla + 3, 5, ax=0.5) + 0.22 * q - pelado) * 9, 0, 1)[..., None]
    c = c * (1 - m) + (hexa(madera_) * (0.65 + 0.6 * fibra)[..., None]) * m
    c = _manchas(c, n, "#2f2a20", semilla + 5, 3, 0.66, 3, 0.55, 4)
    luz = np.where(q < 0.07, 0.38, np.where(q < 0.16, 0.72, np.where(q > 0.93, 1.18, 1.0)))
    for k in range(filas):       # juntas de tabla
        jx = rng.integers(0, n)
        luz[(y * filas // n == k) & (np.abs(x - jx) < 3)] *= 0.55
    c *= luz[..., None]
    if vertical:
        c = np.transpose(c, (1, 0, 2))
    opaca(nombre, c, (128, 128), 48)


def paredes():
    tablas_de("tablas", "#a39a80", "#6f6a58", "#6e5a42", 3)
    tablas_de("tablas_verdes", "#5f6e58", "#3d4a3c", "#75614a", 8, 7, 0.58)
    tablas_de("tablas_crudas", "#7d6750", "#4e3f31", "#8b7358", 14, 5, 0.9, True)
    n = 512                    # pared de troncos
    y, x = np.mgrid[0:n, 0:n]
    q = (y / n * 5) % 1
    f = ruido(n, 40, 5, 4, ax=0.08); g = ruido(n, 4, 6)
    red = np.sqrt(np.clip(1 - ((q - 0.5) / 0.46) ** 2, 0, 1))
    c = hexa("#33261c") + (hexa("#8d6b48") - hexa("#33261c")) * (np.clip(red * (0.55 + 0.45 * f), 0, 1))[..., None]
    c *= np.where(q < 0.45, 1.12, 0.82)[..., None] * (0.85 + 0.3 * g)[..., None]
    c = np.where(((q < 0.06) | (q > 0.94))[..., None], hexa("#8a8272") * (0.55 + 0.3 * g)[..., None], c)
    opaca("troncos", c, (128, 128), 48)


def techos():
    n = 512; filas = 10
    y, x = np.mgrid[0:n, 0:n]
    k = y * filas // n; q = (y / n * filas) % 1
    rng = np.random.default_rng(6)
    u = (x / n * 9 + (k % 2) * 0.5) % 9
    t = rng.uniform(0.62, 1.12, (filas, 9))[k, u.astype(int)]
    c = hexa("#5a4a3e") * t[..., None] * (0.8 + 0.35 * ruido(n, 40, 3, 3)[..., None])
    c *= np.where(q > 0.86, 0.40, np.where(q > 0.72, 1.15, 0.92))[..., None] * np.where((u % 1 < 0.05), 0.55, 1)[..., None]
    c = _manchas(c, n, "#5b6a2e", 9, 4, 0.58, 5, 0.85)
    opaca("tejas", c, (128, 128), 48)
    q = (x / n * 8) % 1        # chapa acanalada con óxido que chorrea
    c = hexa("#7f8480") * (0.62 + 0.42 * np.sin(q * 2 * np.pi))[..., None] ** 0.8
    c = _manchas(c, n, "#7a3f1e", 12, 3, 0.52, 4, 0.9, 4)
    c = _manchas(c, n, "#40261a", 17, 5, 0.66, 5, 0.8, 3)
    opaca("chapa", c, (128, 128), 48)


def muros():
    n = 512
    f, g = ruido(n, 70, 3, 3), ruido(n, 4, 4, 5)
    c = hexa("#6d6a62") * (0.72 + 0.30 * g + 0.18 * f)[..., None]
    c = _manchas(c, n, "#383630", 8, 5, 0.62, 4, 0.7)
    opaca("cemento", c, (128, 128), 32)
    y, x = np.mgrid[0:n, 0:n]
    k = y * 8 // n; q = (y / n * 8) % 1; u = (x / n * 4 + (k % 2) * 0.5) % 4
    rng = np.random.default_rng(2)
    t = rng.uniform(0.7, 1.15, (8, 4))[k, u.astype(int)]
    c = hexa("#8a4a34") * t[..., None] * (0.8 + 0.35 * f)[..., None]
    c = np.where(((q < 0.12) | (u % 1 < 0.05))[..., None], hexa("#79705f") * (0.7 + 0.4 * f)[..., None], c)
    c = _manchas(c, n, "#2a211c", 5, 4, 0.60, 4, 0.75)
    opaca("ladrillo", c, (128, 128), 32)


def pintura_metal():
    """Chapa pintada: base clara para teñir con el color por vértice, óxido en las orillas."""
    n = 512
    c = np.ones((n, n, 3)) * 205 * (0.86 + 0.14 * ruido(n, 5, 3, 5))[..., None]
    c = _manchas(c, n, "#7a4526", 7, 9, 0.72, 8, 0.95)
    c = _manchas(c, n, "#6a6258", 21, 4, 0.60, 3, 0.45, 4)
    opaca("chapa_pintada", c, (128, 128), 40)


def ventanas():
    rng = np.random.default_rng(5)
    def base(an, al, S=4):
        im = Image.new("RGB", (an * S, al * S), (20, 24, 27)); return im, ImageDraw.Draw(im), S
    # ventana de guillotina con cortina
    im, d, S = base(128, 128)
    for i in range(128):
        t = i / 128
        d.line((0, i * S, 128 * S, i * S), fill=(int(24 + 26 * (1 - t)), int(29 + 28 * (1 - t)), int(34 + 28 * (1 - t))), width=S)
    for lado in (-1, 1):
        for i in range(9):
            x0 = (10 + i * 5) if lado < 0 else (118 - i * 5)
            cae = 6 * np.sin(i * 1.7)
            c = np.array([158, 138, 104]) * (0.55 + 0.42 * (i % 2)) * (1 - i * 0.03)
            d.polygon([(x0 * S, 8 * S), ((x0 + 5 * -lado) * S, 8 * S), ((x0 + (5 - i * 1.3) * -lado) * S, (112 + cae) * S), ((x0 - i * 1.3 * -lado) * S, (112 + cae) * S)], fill=tuple(c.astype(int)))
    marco, osc = (150, 140, 116), (84, 76, 62)
    for r in ((0, 0, 128, 8), (0, 118, 128, 128), (0, 0, 8, 128), (120, 0, 128, 128), (8, 60, 120, 66), (61, 8, 66, 60)):
        d.rectangle([q * S for q in r], fill=marco); d.line((r[0] * S, r[3] * S, r[2] * S, r[3] * S), fill=osc, width=S * 2)
    opaca("ventana", im, (128, 128), 40, 40)
    # vitrina de tienda: latas, cajas y un letrero torcido
    im, d, S = base(256, 128)
    for est in (54, 92, 122):
        d.rectangle((6 * S, est * S, 250 * S, (est + 3) * S), fill=(92, 74, 54))
        x = 10
        while x < 240:
            w, h = rng.integers(6, 15), rng.integers(12, 27)
            c = [np.array(q) for q in ((132, 60, 42), (148, 118, 62), (70, 84, 72), (120, 108, 88), (60, 66, 84), (150, 90, 50))][rng.integers(6)] * rng.uniform(0.35, 0.72)
            if rng.random() < 0.80:
                d.rectangle((x * S, (est - h) * S, (x + w) * S, est * S), fill=tuple(c.astype(int)))
                d.rectangle(((x + 1) * S, (est - h * 0.7) * S, (x + w - 1) * S, (est - h * 0.35) * S), fill=tuple((c * 1.5).clip(0, 170).astype(int)))
            x += w + rng.integers(1, 5)
    vid = np.array(im, float); yy, xx = np.mgrid[0:vid.shape[0], 0:vid.shape[1]]
    br = np.clip(1 - np.abs(((xx + yy * 0.9) / S % 130) - 40) / 13, 0, 1)[..., None]      # brillo del vidrio
    im = Image.fromarray((vid * (0.80) + br * np.array([26, 30, 32])).clip(0, 255).astype(np.uint8)); d = ImageDraw.Draw(im)
    for r in ((0, 0, 256, 6), (0, 122, 256, 128), (0, 0, 6, 128), (250, 0, 256, 128), (83, 0, 88, 128), (168, 0, 173, 128)):
        d.rectangle([q * S for q in r], fill=(126, 112, 88)); d.line((r[0] * S, r[3] * S, r[2] * S, r[3] * S), fill=osc, width=S * 2)
    opaca("vitrina", im, (256, 128), 64, 40)
    # puerta de madera con vidrio y mosquitero
    im, d, S = base(128, 256)
    f = np.array(Image.fromarray((ruido(512, 40, 3, 3, ax=0.08).T * 255).astype(np.uint8)).resize((128 * S, 256 * S)), float)[..., None] / 255
    im = Image.fromarray((np.array([104, 74, 50]) * (0.62 + 0.5 * f)).astype(np.uint8)); d = ImageDraw.Draw(im)
    for r in ((18, 18, 110, 116), (18, 138, 58, 236), (70, 138, 110, 236)):
        d.rectangle([q * S for q in r], fill=(46, 33, 24) if r[1] > 100 else (26, 31, 34)); d.line((r[0] * S, r[3] * S, r[2] * S, r[3] * S), fill=(146, 108, 74), width=2 * S); d.line((r[2] * S, r[1] * S, r[2] * S, r[3] * S), fill=(130, 96, 66), width=2 * S)
        if r[1] > 100:
            d.rectangle([(r[0] + 5) * S, (r[1] + 6) * S, (r[2] - 5) * S, (r[3] - 6) * S], fill=(98, 70, 48))
    d.line((64 * S, 18 * S, 64 * S, 116 * S), fill=(98, 70, 48), width=4 * S); d.line((18 * S, 67 * S, 110 * S, 67 * S), fill=(98, 70, 48), width=4 * S)
    d.ellipse((112 * S, 126 * S, 120 * S, 134 * S), fill=(170, 142, 78))
    opaca("puerta", im, (64, 128), 40, 40)


def telas_y_cortes():
    """Lona de carpa (un paño de 0 a 1: abajo el barro, a los lados la costura) y corte de tronco con sus anillos."""
    n = 512
    y, x = np.mgrid[0:n, 0:n] / n
    f = ruido(n, 3, 4, 5); tr = ruido(n, 120, 2, 2)
    h = np.sin((x * 3 + f * 0.8) * 2 * np.pi) * 0.5 + 0.5
    c = np.ones((n, n, 3)) * 200 * (0.74 + 0.22 * h * (0.3 + 0.7 * y) + 0.10 * tr)[..., None]
    c *= (1 + np.clip(relieve(gaussian_filter(h + f, 5), 9), -0.3, 0.3))[..., None]
    cost = np.min([np.abs(x - q) for q in (0.02, 0.5, 0.98)], 0)
    c *= np.where(cost < 0.006, 0.55, np.where(cost < 0.018, 0.86, 1.0))[..., None]
    c *= np.where(np.abs(y - 0.035) < 0.006, 0.6, 1.0)[..., None]
    barro = np.clip((y - 0.80 + (f - 0.5) * 0.25) * 6, 0, 1)[..., None]
    c = c * (1 - 0.75 * barro) + hexa("#4c3c2a") * 0.75 * barro
    c = _manchas(c, n, "#5c5a3c", 17, 5, 0.66, 5, 0.5)
    par = (np.abs(x - 0.72) < 0.085) & (np.abs(y - 0.45) < 0.07)       # un parche
    c[par] *= 0.80
    bor = par & ~((np.abs(x - 0.72) < 0.075) & (np.abs(y - 0.45) < 0.06)); c[bor] *= 0.7
    opaca("lona", c, (128, 128), 32)
    r = np.hypot(x - 0.5, y - 0.5) + (ruido(n, 4, 9, 3) - 0.5) * 0.04
    a = np.arctan2(y - 0.5, x - 0.5)
    c = hexa("#b08a56") * (0.72 + 0.26 * (np.sin(r * 130) * 0.5 + 0.5) + 0.08 * tr)[..., None]
    grieta = np.min([np.abs(np.angle(np.exp(1j * (a - q)))) * r for q in (0.4, 2.3, 3.9, 5.2)], 0)
    c = np.where((grieta < 0.006)[..., None] & (r < 0.40)[..., None], c * 0.45, c)
    c = np.where((r > 0.445)[..., None], hexa("#4a3828") * (0.8 + 0.4 * tr)[..., None], c)
    c = _manchas(c, n, "#5a4a34", 8, 4, 0.60, 4, 0.5)
    opaca("corte", c, (64, 64), 24)


TODAS = [cortezas, quemadas, ceniza, granito, suelo, musgo, tierra, asfalto, piedra, rama_abeto, rama_pino, rama_arce, ramas_secas, arandano, helecho, pastos, hojas, lejos, nubes, paredes, techos, muros, pintura_metal, ventanas, telas_y_cortes]

if __name__ == "__main__":
    pide = sys.argv[1:]
    for f in TODAS:
        if not pide or f.__name__ in pide:
            f()
