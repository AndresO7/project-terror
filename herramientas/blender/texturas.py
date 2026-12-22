"""Texturas del entorno, dibujadas con numpy y PIL. Todas se repiten sin costura salvo las de recorte."""
import os, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy.ndimage import gaussian_filter, zoom

RAIZ = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
SAL = os.path.join(RAIZ, "materiales", "texturas")
os.makedirs(SAL, exist_ok=True)


def hexa(c):
    return np.array([int(c[i:i + 2], 16) for i in (1, 3, 5)], float)


def ruido(n, celdas, semilla, octavas=4, ax=1.0):
    """Ruido periódico n x n. celdas: periodos por lado; ax estira en x."""
    rng = np.random.default_rng(semilla)
    r = np.zeros((n, n)); a = 1.0
    for o in range(octavas):
        cy, cx = int(celdas * 2 ** o), max(1, int(celdas * ax * 2 ** o))
        if max(cy, cx) > n // 2:
            break
        g = rng.random((cy, cx))
        y, x = np.arange(n) / n * cy, np.arange(n) / n * cx
        yi, xi = y.astype(int), x.astype(int)
        fy, fx = y - yi, x - xi
        fy, fx = (fy * fy * (3 - 2 * fy))[:, None], (fx * fx * (3 - 2 * fx))[None]
        A = g[np.ix_(yi % cy, xi % cx)]; B = g[np.ix_(yi % cy, (xi + 1) % cx)]
        C = g[np.ix_((yi + 1) % cy, xi % cx)]; D = g[np.ix_((yi + 1) % cy, (xi + 1) % cx)]
        r += a * ((A * (1 - fx) + B * fx) * (1 - fy) + (C * (1 - fx) + D * fx) * fy)
        a *= 0.5
    return (r - r.min()) / np.ptp(r)


def guarda(nombre, a):
    im = a if isinstance(a, Image.Image) else Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))
    im.save(os.path.join(SAL, nombre + ".png"), optimize=True)
    print("[textura]", nombre, im.size)


def normal(h, fuerza):
    dx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * fuerza
    dy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * fuerza
    n = np.stack([-dx, dy, np.ones_like(h)], -1)
    n /= np.linalg.norm(n, axis=-1, keepdims=True)
    return n * 127.5 + 127.5


def repetido(dr_fn, n, m):
    """Dibuja en un lienzo con copias en los bordes para que repita."""
    for dx in (-n, 0, n):
        for dy in (-n, 0, n):
            dr_fn(dx, dy)


def suelo():
    """Alfombra de agujas, ramitas y hojas de arce."""
    n = 1024
    rng = np.random.default_rng(5)
    base = ruido(n, 6, 1)[..., None] * (hexa("#6b4d2c") - hexa("#33251a")) + hexa("#33251a")
    im = Image.fromarray(base.astype(np.uint8)); dr = ImageDraw.Draw(im)
    alto = Image.new("L", (n, n), 60); da = ImageDraw.Draw(alto)
    tonos = [hexa(c) for c in ("#8a6234", "#a57a42", "#6d4a28", "#59401f", "#b08a50", "#4a3420", "#7a6a3a")]
    for i in range(5200):
        x, y = rng.random(2) * n; a = rng.random() * np.pi; L = rng.uniform(10, 34)
        c = tuple((tonos[rng.integers(7)] * rng.uniform(0.7, 1.15)).clip(0, 255).astype(int)); w = int(rng.integers(1, 4))
        h = int(80 + 150 * i / 5200)
        dx, dy = np.cos(a) * L, np.sin(a) * L
        for ox in (-n, 0, n):
            for oy in (-n, 0, n):
                if -40 < x + ox < n + 40 and -40 < y + oy < n + 40:
                    dr.line((x + ox, y + oy, x + ox + dx, y + oy + dy), fill=c, width=w)
                    da.line((x + ox, y + oy, x + ox + dx, y + oy + dy), fill=h, width=w)
    hoja = [hexa(c) for c in ("#a8702c", "#8a5424", "#b98a3c", "#6f4a24")]
    for i in range(70):
        x, y = rng.random(2) * n; r = rng.uniform(16, 34); a0 = rng.random() * 6.28
        pts = []
        for k in range(20):
            t = k / 20 * 2 * np.pi
            rr = r * (0.55 + 0.45 * abs(np.cos(t * 2.5))) * rng.uniform(0.85, 1.1)
            pts.append((np.cos(t + a0) * rr, np.sin(t + a0) * rr))
        c = tuple((hoja[rng.integers(4)] * rng.uniform(0.6, 1.0)).astype(int))
        for ox in (-n, 0, n):
            for oy in (-n, 0, n):
                q = [(x + ox + a, y + oy + b) for a, b in pts]
                dr.polygon(q, fill=c); da.polygon(q, fill=int(rng.integers(150, 230)))
                for k in range(0, 20, 4):
                    dr.line((x + ox, y + oy, *q[k]), fill=tuple(int(v * 0.6) for v in c), width=1)
    guarda("suelo", im)
    guarda("suelo_n", normal(gaussian_filter(np.array(alto, float) / 255, 0.8, mode="wrap"), 3.2))


def musgo():
    n = 512
    h = ruido(n, 10, 3, 5); f = ruido(n, 60, 9, 3)
    c = hexa("#3c4a1c") + (hexa("#7f8a35") - hexa("#3c4a1c")) * (h * 0.6 + f * 0.5)[..., None]
    c += (f[..., None] > 0.72) * np.array([22, 24, 6])
    guarda("musgo", c)
    guarda("musgo_n", normal(gaussian_filter(h * 0.7 + f * 0.5, 0.7, mode="wrap"), 6))


def corteza():
    """Corteza de abeto de Douglas: placas verticales y surcos hondos."""
    n = 1024
    def cresta(cx, s):
        r = ruido(n, 3, s, 3, ax=cx)
        return 1 - np.abs(r * 2 - 1)
    a, b = cresta(5, 2), cresta(9, 7)
    h = np.clip(1.25 * a ** 0.7 - 0.55 * b ** 4, 0, 1)
    g = ruido(n, 24, 11, 4, ax=3)
    h = np.clip(h * 0.85 + g * 0.22, 0, 1)
    sur = np.clip((h - 0.32) / 0.5, 0, 1)
    c = hexa("#2a1e17") + (hexa("#8c7058") - hexa("#2a1e17")) * sur[..., None]
    c = c * (0.82 + 0.3 * g[..., None]) + ruido(n, 5, 21)[..., None] * np.array([6, 9, 2])
    guarda("corteza", c)
    guarda("corteza_n", normal(gaussian_filter(h, 1.2, mode="wrap"), 9))


def madera():
    n = 512
    r = ruido(n, 2, 4, 4, ax=1); y = np.arange(n)[:, None] / n
    v = np.sin((y * 18 + r * 2.6) * 2 * np.pi) * 0.5 + 0.5
    f = ruido(n, 40, 8, 3, ax=0.05)
    c = hexa("#7a5f40") + (hexa("#b39468") - hexa("#7a5f40")) * (0.45 * v + 0.55 * f)[..., None]
    guarda("madera", c)


def carton():
    n = 512
    f = ruido(n, 90, 3, 3, ax=0.1); r = ruido(n, 4, 7)
    c = hexa("#b08c5c") * (0.86 + 0.14 * f + 0.10 * r)[..., None]
    y = np.arange(n) % 8 < 1
    c[y] *= 0.965
    guarda("carton", c)


def grano():
    guarda("grano", np.stack([ruido(256, 8, 1, 5) * 255, ruido(256, 24, 2, 4) * 255, ruido(256, 3, 3, 6) * 255], -1))


def tejido():
    n = 256; k = 16
    y, x = np.mgrid[0:n, 0:n]
    u, w = (x % (n / k)) / (n / k), y / (n / k) * 1.4
    d = np.where(u < 0.5, u, 1 - u) * 2
    p = np.abs(((w * 0.7142857 + d * 0.5) % 1) - 0.5) * 2
    c = 165 + 90 * p * np.clip(d * 3, 0.3, 1)
    guarda("tejido", np.repeat(c[..., None], 3, -1))


def mosaico(nombre, fn, n=512, fondo=(0, 0, 0, 0)):
    im = Image.new("RGBA", (n * 2, n * 2), fondo); d = ImageDraw.Draw(im)
    for dx in (-2 * n, 0, 2 * n):
        for dy in (-2 * n, 0, 2 * n):
            fn(d, dx, dy)
    guarda(nombre, im.resize((n, n), Image.LANCZOS))


def patitos():
    def pato(d, x, y, s, g):
        f = lambda px: x + g * px * s
        am, os_, na = "#d9a62e", "#5b3a18", "#c4601f"
        def el(cx, cy, rx, ry, c):
            a, b = sorted((f(cx - rx), f(cx + rx)))
            d.ellipse((a, y + (cy - ry) * s, b, y + (cy + ry) * s), fill=c, outline=os_, width=max(2, int(3 * s)))
        el(0, 12, 38, 26, am)
        d.polygon([(f(-30), y + 4 * s), (f(-54), y - 14 * s), (f(-20), y - 6 * s)], fill=am, outline=os_)
        el(26, -22, 20, 19, am)
        d.polygon([(f(43), y - 27 * s), (f(68), y - 19 * s), (f(43), y - 12 * s)], fill=na, outline=os_)
        el(32, -27, 3.4, 3.4, os_)
        a, b = sorted((f(-20), f(12)))
        d.arc((a, y - 2 * s, b, y + 24 * s), 20, 160, fill=os_, width=max(2, int(4 * s)))
    pos = [(200, 190, 1.75, 1), (710, 330, 1.6, -1), (330, 720, 1.65, -1), (840, 850, 1.75, 1)]
    mosaico("patitos", lambda d, dx, dy: [pato(d, x + dx, y + dy, s, g) for x, y, s, g in pos])


def estampados():
    n = 512
    y, x = np.mgrid[0:n, 0:n]
    def rgba(m, c, a=255):
        o = np.zeros((n, n, 4)); o[..., :3] = hexa(c); o[..., 3] = m * a
        return Image.fromarray(o.astype(np.uint8))
    guarda("rayas", rgba((x % 128 < 34) * 1.0, "#3a4a63", 235))
    guarda("cuadros", rgba(np.clip((x % 128 < 52) * 0.55 + (y % 128 < 52) * 0.55, 0, 1), "#6e2a22", 230))
    def lun(d, dx, dy):
        for i in range(4):
            for j in range(4):
                cx, cy = i * 256 + (j % 2) * 128 + 64 + dx, j * 256 + 128 + dy
                d.ellipse((cx - 44, cy - 44, cx + 44, cy + 44), fill="#7a3b46")
    mosaico("lunares", lun)
    def ovejas(d, dx, dy):
        for cx, cy in ((240, 260), (740, 520), (300, 800)):
            for a in range(8):
                r = 52; px, py = cx + dx + np.cos(a * .785) * 62, cy + dy + np.sin(a * .785) * 36
                d.ellipse((px - r, py - r, px + r, py + r), fill="#b9ab8c")
            d.ellipse((cx + dx + 60, cy + dy - 60, cx + dx + 130, cy + dy + 10), fill="#2e2620")
            for q in (-40, 30):
                d.rectangle((cx + dx + q, cy + dy + 60, cx + dx + q + 14, cy + dy + 115), fill="#2e2620")
    mosaico("ovejas", ovejas)
    def cohetes(d, dx, dy):
        for cx, cy in ((220, 300), (720, 720)):
            x, y = cx + dx, cy + dy
            d.polygon([(x, y - 130), (x + 46, y - 40), (x + 46, y + 80), (x - 46, y + 80), (x - 46, y - 40)], fill="#8f3a2a")
            d.polygon([(x + 46, y + 20), (x + 90, y + 110), (x + 46, y + 80)], fill="#c49a3a"); d.polygon([(x - 46, y + 20), (x - 90, y + 110), (x - 46, y + 80)], fill="#c49a3a")
            d.ellipse((x - 20, y - 40, x + 20, y), fill="#9fb3b5"); d.polygon([(x - 26, y + 84), (x, y + 150), (x + 26, y + 84)], fill="#d08a2c")
    mosaico("cohetes", cohetes)


def recortes():
    """Con transparencia: rama de abeto, fronda de helecho, hoja de arce, pasto."""
    rng = np.random.default_rng(9)
    S = 2
    # rama de abeto (base abajo al centro)
    im = Image.new("RGBA", (512 * S, 512 * S), (52, 62, 34, 0)); d = ImageDraw.Draw(im)
    def ramita(x, y, a, L, w, prof):
        n = int(L / (5 * S)); px, py = x, y
        for i in range(n):
            t = i / n
            a2 = a + 0.10 * np.sin(t * 5 + prof)
            qx, qy = px + np.cos(a2) * L / n, py - np.sin(a2) * L / n
            d.line((px, py, qx, qy), fill="#4a3826", width=max(1, int(w * (1 - t) + 1)))
            for sg in (-1, 1):
                b = a2 + sg * rng.uniform(0.7, 1.15); l = 17 * S * (1 - 0.45 * t) * rng.uniform(0.7, 1.1)
                c = [hexa("#3f4d24"), hexa("#55632d"), hexa("#6d7637"), hexa("#2f3a1e")][rng.integers(4)]
                d.line((px, py, px + np.cos(b) * l, py - np.sin(b) * l), fill=tuple(c.astype(int)), width=int(1.7 * S))
            if prof == 0 and i % 5 == 2 and t < 0.9:
                for sg in (-1, 1):
                    ramita(px, py, a2 + sg * rng.uniform(0.6, 0.95), L * 0.42 * (1 - t * 0.75), w * 0.5, 1)
            px, py = qx, qy
    ramita(256 * S, 508 * S, np.pi / 2, 480 * S, 9 * S, 0)
    guarda("rama_abeto", im.resize((512, 512), Image.LANCZOS))
    # fronda de helecho
    im = Image.new("RGBA", (256 * S, 1024 * S), (62, 78, 34, 0)); d = ImageDraw.Draw(im)
    for i in range(62):
        t = i / 62; y = (1015 - 1000 * t) * S; L = 118 * S * np.sin(np.pi * min(1, 0.14 + t * 0.93)) ** 0.75
        for sg in (-1, 1):
            c = (hexa("#46591f") * (1 - t) + hexa("#76853a") * t) * rng.uniform(0.8, 1.12)
            x0 = 128 * S; ex, ey = x0 + sg * L, y - 26 * S - L * 0.12; w = 8.5 * S
            d.polygon([(x0, y - w), (x0 + sg * L * 0.55, (y + ey) / 2 - w * 0.9), (ex, ey), (x0 + sg * L * 0.55, (y + ey) / 2 + w * 0.8), (x0, y + w)],
                      fill=tuple(c.clip(0, 255).astype(int)))
            d.line((x0, y, ex, ey), fill=(48, 58, 26), width=S)
    d.line((128 * S, 1020 * S, 128 * S, 18 * S), fill="#5a4a28", width=5 * S)
    guarda("helecho", im.resize((256, 1024), Image.LANCZOS))
    # hojas de arce, 4 en una lámina
    im = Image.new("RGBA", (512 * S, 512 * S), (120, 80, 36, 0)); d = ImageDraw.Draw(im)
    for j, (cx, cy) in enumerate(((128, 128), (384, 128), (128, 384), (384, 384))):
        c = [hexa("#b07a30"), hexa("#8a5626"), hexa("#c09a48"), hexa("#6d4a26")][j]
        cx, cy = cx * S, (cy + 18) * S; R = 112 * S; pts = []
        lob = [(-2.35, 0.55), (-1.95, 0.42), (-1.62, 0.88), (-1.2, 0.46), (-0.86, 0.95), (-0.55, 0.52), (-0.2, 0.62), (0.0, 1.02), (0.2, 0.62), (0.55, 0.52), (0.86, 0.95), (1.2, 0.46), (1.62, 0.88), (1.95, 0.42), (2.35, 0.55), (3.14, 0.18)]
        for a, r in lob:
            r *= rng.uniform(0.92, 1.05); pts.append((cx + np.sin(a) * R * r, cy - np.cos(a) * R * r))
        d.polygon(pts, fill=tuple(c.astype(int)))
        for a, r in lob:
            if r > 0.8:
                d.line((cx, cy, cx + np.sin(a) * R * r * 0.9, cy - np.cos(a) * R * r * 0.9), fill=tuple((c * 0.55).astype(int)), width=3 * S)
        d.line((cx, cy, cx + 6 * S, cy + R * 0.62), fill=tuple((c * 0.6).astype(int)), width=4 * S)
    guarda("hojas", im.resize((512, 512), Image.LANCZOS))
    # mata de pasto seco
    im = Image.new("RGBA", (256 * S, 256 * S), (110, 100, 50, 0)); d = ImageDraw.Draw(im)
    for i in range(70):
        x = rng.normal(128, 26) * S; a = rng.normal(0, 0.38); L = rng.uniform(90, 235) * S
        c = tuple((hexa("#8a7a3a") * rng.uniform(0.6, 1.15)).clip(0, 255).astype(int))
        q = [(x, 256 * S), (x + np.sin(a) * L * .5, 256 * S - L * .55), (x + np.sin(a * 1.7) * L, 256 * S - np.cos(a * 1.7) * L)]
        d.line(q, fill=c, width=3 * S, joint="curve")
    guarda("pasto", im.resize((256, 256), Image.LANCZOS))


if __name__ == "__main__":
    for f in (suelo, musgo, corteza, madera, carton, grano, tejido, patitos, estampados, recortes):
        f()
