"""Texturas de ropa y objetos, y las herramientas para dibujarlas (numpy y PIL). El bosque y la carretera: texturas_ps2.py."""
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
    pos = [(230, 210, 2.5, 1), (740, 330, 2.35, -1), (300, 720, 2.35, -1), (800, 830, 2.5, 1)]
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


if __name__ == "__main__":
    for f in (madera, carton, grano, tejido, patitos, estampados):
        f()
