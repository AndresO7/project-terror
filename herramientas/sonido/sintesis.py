"""Todos los sonidos de la demo, sintetizados. Nada grabado, nada externo.
Uso: /opt/blender-py/bin/python herramientas/sonido/sintesis.py [nombres...]   (sin nombres: todos; «miedo»: los de miedo.py)
Escribe sonidos/<nombre>.ogg y una tabla con duración, pico y volumen medio."""
import os, subprocess, sys, zlib
import numpy as np
from scipy.signal import butter, sosfilt, sosfiltfilt, fftconvolve

FS = 44100
AQUI = os.path.dirname(os.path.abspath(__file__))
SALIDA = os.path.join(AQUI, "..", "..", "sonidos")
TODOS = {}


def sonido(pico=0.8, lazo=0.0):
    def d(fn):
        TODOS[fn.__name__] = (fn, pico, lazo)
        return fn
    return d


# ------------------------------------------------------------ utilería
def S(t):
    return int(round(t * FS))


def T(d):
    return np.arange(S(d)) / FS


def blanco(d, r):
    return r.standard_normal(S(d))


def rosa(d, r, pend=1.0):
    n = S(d)
    X = np.fft.rfft(r.standard_normal(n))
    f = np.fft.rfftfreq(n, 1 / FS)
    X[1:] /= f[1:] ** (pend / 2)
    X[0] = 0
    x = np.fft.irfft(X, n)
    return x / x.std()


def banda(x, a, b, orden=2):
    return sosfilt(butter(orden, [a, min(b, FS * 0.49)], "band", fs=FS, output="sos"), x)


def bajo(x, f, orden=2):
    return sosfilt(butter(orden, f, "low", fs=FS, output="sos"), x)


def alto(x, f, orden=2):
    return sosfilt(butter(orden, f, "high", fs=FS, output="sos"), x)


def lenta(d, r, f=0.2, lo=0.0, hi=1.0):
    """Curva al azar que cambia despacio (f en Hz)."""
    n = max(int(d * f) + 4, 5)
    y = r.random(n)
    t = np.linspace(0, n - 1.001, S(d))
    i = t.astype(int)
    u = t - i
    u = u * u * (3 - 2 * u)
    return lo + (hi - lo) * (y[i] * (1 - u) + y[np.minimum(i + 1, n - 1)] * u)


def env(d, ata=0.005, cae=0.1, pot=1.0):
    t = T(d)
    return np.clip(t / max(ata, 1e-4), 0, 1) * np.exp(-np.clip(t - ata, 0, None) / cae) ** pot


def campana(d, pot=1.0):
    return np.sin(np.pi * np.linspace(0, 1, S(d))) ** pot


def poner(x, y, t, g=1.0):
    i = S(t)
    if i >= len(x):
        return
    n = min(len(y), len(x) - i)
    x[i:i + n] += y[:n] * g


def sala(x, r, seg=0.8, mezcla=0.25, brillo=3500, pre=0.012):
    """Eco de bosque: cola de ruido filtrado."""
    n = S(seg)
    ir = r.standard_normal(n) * np.exp(-np.arange(n) / FS / (seg / 5))
    ir = bajo(ir, brillo)
    ir = np.concatenate([np.zeros(S(pre)), ir])
    h = fftconvolve(x, ir)
    h *= mezcla * np.abs(x).max() / max(np.abs(h).max(), 1e-9)
    h[:len(x)] += x
    return h


def fase(f):
    return 2 * np.pi * np.cumsum(f) / FS


def cuerda(f, d, r, amortigua=0.996, brillo=0.5):
    """Karplus-Strong."""
    n = S(d)
    p = int(FS / f)
    buf = r.uniform(-1, 1, p)
    buf = np.convolve(buf, np.ones(3) / 3, "same") * brillo + buf * (1 - brillo)
    out = np.empty(n)
    for i in range(0, n, p):
        k = min(p, n - i)
        out[i:i + k] = buf[:k]
        buf = amortigua * 0.5 * (buf + np.roll(buf, 1))
    return out


def formantes(x, fs, anchos=(90, 110, 160), g=(1, 0.6, 0.3)):
    y = np.zeros_like(x)
    for f, a, k in zip(fs, anchos, g):
        y += k * banda(x, max(f - a, 60), f + a, 1)
    return y


def glotis(f0, d, r, aire=0.02):
    """Pulso de voz con algo de temblor."""
    f = f0 * (1 + 0.012 * (lenta(d, r, 9) - 0.5)) * np.ones(S(d))
    p = fase(f) / (2 * np.pi) % 1
    x = np.where(p < 0.6, np.sin(np.pi * p / 0.6) ** 2, 0) - 0.3
    return np.diff(x, prepend=x[0]) * 14 + aire * r.standard_normal(len(x))


def grano(d, a, b, r, cae=None):
    return banda(blanco(d + 0.012, r), a, b)[S(0.01):][:S(d)] * env(d, 0.0008, cae or d / 4)


# ------------------------------------------------------------ ambientes (en lazo)
@sonido(0.5, 3.0)
def viento(r):
    d = 27.0
    x = np.zeros(S(d))
    for a, b, f, g in ((90, 260, 0.13, 1.0), (240, 620, 0.21, 0.75), (600, 1500, 0.30, 0.34), (1800, 5200, 0.24, 0.13)):
        x += banda(rosa(d, r), a, b) * lenta(d, r, f, 0.12, 1.0) ** 1.6 * g
    return x


@sonido(0.45, 2.0)
def pajaros(r):
    d = 26.0
    x = np.zeros(S(d))

    def trino(f0, notas, dur, salto):
        n = S(dur)
        t = np.linspace(0, 1, n)
        y = np.zeros(S((dur + 0.05) * notas) + 10)
        for k in range(notas):
            f = f0 * (1 + salto * np.sin(np.pi * t) * (1 if k % 2 else 0.6)) * (1 - 0.02 * k)
            poner(y, np.sin(fase(f)) * campana(dur, 1.4), k * (dur + 0.045), 1 - 0.06 * k)
        return y
    for t0, f0, n, du, sa, g in ((1.2, 3300, 4, 0.09, 0.22, 0.5), (4.9, 4700, 7, 0.05, 0.12, 0.28), (8.3, 2500, 2, 0.26, -0.12, 0.55), (12.0, 3400, 4, 0.09, 0.22, 0.4),
                                 (14.6, 5200, 9, 0.035, 0.18, 0.2), (17.8, 2450, 2, 0.28, -0.12, 0.45), (20.4, 3250, 5, 0.09, 0.22, 0.36), (22.9, 4600, 6, 0.05, 0.12, 0.2)):
        poner(x, trino(f0 * r.uniform(0.97, 1.03), n, du, sa), t0, g)
    # un cuervo, lejos
    for k in range(3):
        c = formantes(glotis(330, 0.30, r, 0.25), (1100, 1700, 2600)) * campana(0.30, 0.6)
        poner(x, c / np.abs(c).max(), 10.2 + k * 0.52, 0.10)
    return sala(x, r, 1.8, 0.55, 3000)[:S(d)]


@sonido(0.4, 1.0)
def grillos(r):
    d = 13.0
    x = np.zeros(S(d))
    for f, per, n, g, des in ((4180, 0.75, 3, 1.0, 0.0), (4520, 1.0, 4, 0.55, 0.31), (3890, 0.6, 2, 0.4, 0.17), (4870, 1.5, 5, 0.25, 0.7)):
        t0 = des
        while t0 < d:
            for k in range(n):
                u = 0.021
                poner(x, np.sin(2 * np.pi * f * T(u)) * campana(u, 1.2), t0 + k * 0.034, g * (0.8 + 0.2 * k / n))
            t0 += per
    return x + 0.02 * banda(rosa(d, r), 1500, 6000)


@sonido(0.7, 2.0)
def fogata(r):
    d = 20.0
    x = banda(rosa(d, r), 60, 420) * lenta(d, r, 1.6, 0.4, 1.0) * 0.20
    x += banda(rosa(d, r), 900, 5000) * lenta(d, r, 2.4, 0.0, 1.0) ** 2 * 0.05
    for t in np.cumsum(r.exponential(0.085, 230)):
        u = r.uniform(0.004, 0.022)
        poner(x, grano(u, r.uniform(700, 2500), r.uniform(3500, 9000), r), t, r.pareto(2.6) * 0.16 + 0.03)
    for t in np.cumsum(r.exponential(2.3, 9)):
        poner(x, grano(0.05, 300, 3200, r, 0.012), t, r.uniform(0.5, 1.1))
    return np.tanh(x * 1.1)


@sonido(0.35, 1.0)
def lampara(r):
    d = 9.0
    x = banda(rosa(d, r, 0.5), 2200, 8000) * (0.9 + 0.1 * lenta(d, r, 11))
    return x + banda(rosa(d, r), 160, 420) * 0.35 * lenta(d, r, 6, 0.6, 1)


@sonido(0.5, 1.0)
def lluvia(r):
    d = 15.0
    x = banda(rosa(d, r, 0.45), 500, 11000) * lenta(d, r, 0.3, 0.75, 1.0)
    for t in r.uniform(0, d, 700):
        poner(x, grano(r.uniform(0.003, 0.012), 1200, 9000, r), t, r.uniform(0.4, 2.4))
    return x


@sonido(0.6, 1.0)
def lluvia_plastico(r):
    d = 13.0
    x = 0.10 * banda(rosa(d, r, 0.6), 400, 5000)
    for t in r.uniform(0, d, 1500):
        u = r.uniform(0.012, 0.035)
        f = r.choice([420, 610, 780, 1050, 1400]) * r.uniform(0.85, 1.2)
        g = np.sin(2 * np.pi * f * T(u) * (1 - 0.15 * T(u) / u)) * env(u, 0.0006, u / 4.5)
        poner(x, g + 0.5 * grano(u, 1500, 7000, r, u / 8), t, r.pareto(2.4) * 0.35 + 0.08)
    return np.tanh(x * 0.9)


@sonido(0.55, 1.5)
def gotas(r):
    d = 21.0
    x = np.zeros(S(d))
    for t in np.cumsum(r.exponential(0.42, 60)):
        u = r.uniform(0.05, 0.12)
        f = r.uniform(700, 2300)
        tt = T(u)
        g = np.sin(fase(f * (1 + 0.5 * tt / u))) * env(u, 0.0008, u / 6)
        poner(x, g * 0.6 + grano(u, 900, 6000, r, 0.004), t, r.uniform(0.06, 0.6) ** 1.6)
    return sala(x, r, 1.1, 0.35, 4200)[:S(d)]


@sonido(0.45, 2.0)
def murmullo(r):
    """Gente que habla bajo, sin palabras."""
    d = 20.0
    x = np.zeros(S(d))
    vocales = ((700, 1200, 2500), (450, 1900, 2600), (320, 2200, 2900), (480, 900, 2400), (350, 750, 2300))
    for v in range(6):
        f0 = (105, 128, 96, 178, 205, 118)[v]
        t = r.uniform(0, 2.5)
        while t < d - 0.4:
            for _ in range(r.integers(3, 9)):
                u = r.uniform(0.09, 0.20)
                s = formantes(glotis(f0 * r.uniform(0.88, 1.14), u, r, 0.05), vocales[r.integers(0, 5)]) * campana(u, 0.7)
                poner(x, s, t, r.uniform(0.4, 1.0) * (0.6 if v > 2 else 1.0))
                if r.random() < 0.35:
                    poner(x, grano(0.05, 2500, 6500, r), t - 0.04 if t > 0.05 else 0, 0.05)
                t += u + r.uniform(0.0, 0.05)
            t += r.uniform(0.7, 3.2)
    return sala(bajo(x, 1700), r, 0.7, 0.4, 1500)[:S(d)]


@sonido(0.5, 0.0)
def radio(r):
    """Algo que suena a country de madrugada, original, por un parlante de camioneta."""
    neg = 60 / 76
    comp = 4 * neg
    n = 8
    x = np.zeros(S(comp * n) + S(4))
    m = lambda k: 440 * 2 ** ((k - 69) / 12)
    acordes = [(43, (59, 62, 67)), (43, (59, 62, 67)), (48, (60, 64, 67)), (43, (59, 62, 67)), (40, (59, 64, 67)), (48, (60, 64, 67)), (50, (57, 62, 66)), (50, (57, 60, 66))]
    for c, (b, tri) in enumerate(acordes):
        for q in range(4):
            t = (c * 4 + q) * neg
            if q % 2 == 0:
                poner(x, cuerda(m(b if q == 0 else b + (7 if b < 48 else -5)), 0.9, r, 0.993, 0.9), t, 0.9)
            else:
                for i, k in enumerate(tri):
                    poner(x, cuerda(m(k), 0.45, r, 0.985, 0.4), t + i * 0.012, 0.35)
    # guitarra de acero: notas que resbalan
    mel = [(0, 71, 2), (2, 74, 1), (3, 72, 1), (4, 71, 3), (8, 76, 2), (10, 74, 2), (12, 71, 3), (16, 67, 2), (18, 71, 2), (20, 72, 2), (22, 69, 2), (24, 66, 2), (26, 69, 1), (27, 72, 4)]
    ant = 69
    for t, k, du in mel:
        u = du * neg * 0.98
        tt = T(u)
        nota = ant + (k - ant) * np.clip(tt / 0.16, 0, 1) ** 0.6
        f = m(nota) * (1 + 0.006 * np.sin(2 * np.pi * 5.2 * tt) * np.clip(tt / 0.5, 0, 1))
        p = fase(f)
        s = (np.sin(p) + 0.4 * np.sin(2 * p) + 0.2 * np.sin(3 * p)) * np.clip(tt / 0.05, 0, 1) * np.exp(-tt / 1.6) * np.clip((u - tt) / 0.08, 0, 1)
        poner(x, s, t * neg, 0.42)
        ant = k
    x[:S(4)] += x[S(comp * n):][:S(4)]
    x = np.tanh(banda(x[:S(comp * n)], 380, 2600, 3) * 1.6)
    return x + 0.012 * banda(blanco(comp * n, r), 600, 5000)


# ------------------------------------------------------------ manos y cosas
@sonido(0.5)
def tic(r):
    x = np.zeros(S(0.09))
    poner(x, grano(0.006, 2500, 9000, r, 0.0012), 0, 1)
    poner(x, np.sin(2 * np.pi * 3150 * T(0.02)) * env(0.02, 0.0003, 0.003), 0.0, 0.5)
    poner(x, grano(0.004, 3000, 8000, r, 0.001), 0.032, 0.35)
    return x


@sonido(0.35)
def clic(r):
    return grano(0.03, 1200, 6000, r, 0.003)


@sonido(0.5)
def linterna(r):
    x = np.zeros(S(0.14))
    poner(x, grano(0.02, 900, 5000, r, 0.003), 0, 0.8)
    poner(x, grano(0.03, 500, 4000, r, 0.005), 0.045, 1)
    return x


def _tela(r, d, a=500, b=5000):
    return banda(rosa(d, r, 0.4), a, b) * lenta(d, r, 22, 0, 1) ** 2 * campana(d, 0.8)


@sonido(0.45)
def tela(r):
    return _tela(r, 0.55, 400, 4200)


@sonido(0.4)
def manga(r):
    x = np.zeros(S(0.95))
    for k in range(3):
        poner(x, _tela(r, 0.26, 700, 4500), k * 0.29, 1 - 0.1 * k)
    return x


def _paso(r):
    x = np.zeros(S(0.38))
    poner(x, bajo(blanco(0.10, r), 140) * env(0.10, 0.004, 0.022), 0, 3.2)
    for t in np.sort(r.uniform(0.0, 0.20, 26)):
        poner(x, grano(r.uniform(0.003, 0.014), 900, r.uniform(3500, 8000), r), t, r.uniform(0.1, 0.8) * np.exp(-t / 0.10))
    return x


for _i in (1, 2, 3):
    TODOS["paso_%d" % _i] = (lambda r: _paso(r), 0.5, 0.0)


@sonido(0.5)
def rodillas(r):
    x = np.zeros(S(0.8))
    poner(x, _tela(r, 0.35), 0, 0.7)
    poner(x, _paso(r), 0.18, 1)
    poner(x, _paso(r), 0.36, 0.8)
    return x


def _hojarasca(r, d=0.30):
    x = np.zeros(S(d + 0.05))
    for t in r.uniform(0, d, 95):
        u = r.uniform(0.002, 0.012)
        poner(x, grano(u, r.uniform(1200, 3500), r.uniform(5000, 13000), r), t, (r.pareto(2.2) * 0.3 + 0.08) * np.sin(np.pi * min(t / d, 1)) ** 0.7)
    return np.tanh(x + 0.12 * banda(blanco(d + 0.05, r), 1500, 7000) * campana(d + 0.05))


for _i in (1, 2, 3, 4):
    TODOS["hojarasca_%d" % _i] = (lambda r: _hojarasca(r), 0.6, 0.0)


@sonido(0.6)
def levantar(r):
    x = np.zeros(S(0.7))
    poner(x, _hojarasca(r, 0.25), 0, 0.5)
    t = T(0.14)
    poner(x, np.sin(fase(170 - 420 * t)) * env(0.14, 0.01, 0.035) + 0.4 * grano(0.14, 300, 1800, r, 0.03), 0.24, 0.9)
    return x


@sonido(0.35)
def roce(r):
    return banda(rosa(0.35, r, 0.3), 1200, 5200) * lenta(0.35, r, 28) ** 2 * campana(0.35)


@sonido(0.4)
def olfato(r):
    x = np.zeros(S(1.25))
    for t, u, g in ((0.0, 0.34, 0.7), (0.44, 0.62, 1.0)):
        s = banda(rosa(u, r, 0.4), 900, 4200)
        poner(x, s * np.linspace(0, 1, S(u)) ** 1.2 * np.clip((u - T(u)) / 0.05, 0, 1), t, g)
    return x


@sonido(0.65)
def corte(r):
    x = np.zeros(S(0.30))
    poner(x, banda(blanco(0.12, r), 2200, 9000) * campana(0.12, 1.5), 0, 0.35)
    poner(x, grano(0.05, 250, 2400, r, 0.010), 0.10, 1.0)
    poner(x, np.sin(2 * np.pi * 190 * T(0.06)) * env(0.06, 0.001, 0.014), 0.10, 0.5)
    return x


@sonido(0.5)
def canasta(r):
    x = np.zeros(S(0.45))
    poner(x, np.sin(2 * np.pi * 150 * T(0.10)) * env(0.10, 0.002, 0.022), 0, 0.8)
    for t in r.uniform(0, 0.28, 14):
        f = r.uniform(500, 1400)
        poner(x, np.sin(2 * np.pi * f * T(0.03)) * env(0.03, 0.001, 0.005) + 0.5 * grano(0.03, 900, 5000, r), t, r.uniform(0.05, 0.35) * np.exp(-t / 0.12))
    return x


@sonido(0.5)
def balanza(r):
    d = 1.1
    t = T(d)
    x = sum(g * np.sin(2 * np.pi * f * t) * np.exp(-t / c) for f, g, c in ((612, 0.5, 0.10), (1480, 0.35, 0.16), (2370, 0.2, 0.12), (3920, 0.1, 0.07)))
    resorte = np.sin(2 * np.pi * 96 * t + 3 * np.sin(2 * np.pi * 3.4 * t)) * np.exp(-t / 0.35) * 0.18
    x = x + resorte
    x[:S(0.03)] += grano(0.03, 300, 3000, r, 0.006) * 0.8
    return x


@sonido(0.35)
def marcador(r):
    x = np.zeros(S(1.5))
    for t, u in ((0, 0.22), (0.27, 0.16), (0.48, 0.26), (0.82, 0.18), (1.05, 0.30)):
        s = banda(rosa(u, r, 0.2), 1400, 5200) * campana(u, 0.6)
        s += 0.12 * np.sin(fase(1900 + 260 * lenta(u, r, 20))) * campana(u)
        poner(x, s, t, r.uniform(0.7, 1))
    return x


@sonido(0.45)
def billete(r):
    x = np.zeros(S(0.16))
    poner(x, banda(blanco(0.07, r), 1800, 9000) * campana(0.07, 2), 0, 0.7)
    poner(x, grano(0.03, 1500, 8000, r, 0.005), 0.06, 1)
    return x


@sonido(0.4)
def papel(r):
    x = _tela(r, 0.4, 1800, 9000)
    poner(x, grano(0.03, 400, 5000, r, 0.006), 0.25, 0.7)
    return x


@sonido(0.35)
def lapiz(r):
    x = np.zeros(S(0.7))
    for t in (0, 0.13):
        poner(x, np.sin(2 * np.pi * 1250 * T(0.03)) * env(0.03, 0.0005, 0.004) + 0.5 * grano(0.03, 900, 6000, r, 0.003), t, 0.8)
    poner(x, banda(rosa(0.42, r, 0.4), 500, 2600) * campana(0.42) * 0.5, 0.22)
    return x


@sonido(0.6)
def plastico(r):
    d = 1.3
    x = np.zeros(S(d))
    for t in np.sort(r.beta(1.4, 2.2, 190) * (d - 0.1)):
        poner(x, grano(r.uniform(0.004, 0.03), r.uniform(700, 2200), r.uniform(4000, 11000), r), t, r.pareto(2.2) * 0.25 + 0.05)
    x += banda(rosa(d, r, 0.6), 200, 2500) * campana(d, 1.5) * 0.25
    return np.tanh(x)


def _tos(r, f0):
    x = np.zeros(S(1.0))
    for t, g in ((0, 1.0), (0.33, 0.7)):
        u = 0.22
        s = formantes(glotis(f0, u, r, 1.3), (650, 1300, 2600), (200, 300, 500)) * env(u, 0.006, 0.055)
        poner(x, s / np.abs(s).max(), t, g)
        poner(x, bajo(blanco(0.05, r), 300) * env(0.05, 0.002, 0.012), t, 1.4)
    return sala(x, r, 0.6, 0.2, 2500)


TODOS["tos_1"] = (lambda r: _tos(r, 118), 0.45, 0.0)
TODOS["tos_2"] = (lambda r: _tos(r, 175), 0.45, 0.0)


@sonido(0.45)
def palmada(r):
    x = np.zeros(S(0.8))
    for k in range(2):      # palmadas a una almohada
        poner(x, bajo(blanco(0.16, r), 420) * env(0.16, 0.003, 0.03) * 3 + _tela(r, 0.16) * 0.4, k * 0.33, 1 - 0.2 * k)
    return x


@sonido(0.5)
def botellas(r):
    x = np.zeros(S(0.9))
    for t, k in ((0, 1.0), (0.11, 0.55), (0.42, 0.3)):
        tt = T(0.4)
        poner(x, sum(g * np.sin(2 * np.pi * f * tt) * np.exp(-tt / c) for f, g, c in ((1910, 0.6, 0.07), (3180, 0.45, 0.05), (5240, 0.2, 0.03))), t, k)
    return x


@sonido(0.45)
def cierre(r):
    d = 0.55
    x = np.zeros(S(d + 0.05))
    t = 0.0
    while t < d:
        poner(x, grano(0.006, 1800, 8000, r, 0.0015), t, 0.5 + 0.5 * t / d)
        t += 0.0125 - 0.006 * t / d
    return x + 0.05 * banda(blanco(d + 0.05, r), 1500, 6000)


@sonido(0.6)
def madera(r):
    x = np.zeros(S(0.8))
    for t, f, g in ((0, 210, 1.0), (0.10, 165, 0.7), (0.29, 260, 0.35)):
        tt = T(0.2)
        poner(x, np.sin(2 * np.pi * f * tt) * np.exp(-tt / 0.028) + 0.5 * np.sin(2 * np.pi * f * 2.76 * tt) * np.exp(-tt / 0.014) + 0.5 * grano(0.2, 400, 3000, r, 0.01), t, g)
    return x


@sonido(0.6)
def chispas(r):
    d = 1.6
    x = banda(rosa(d, r), 300, 2200) * env(d, 0.10, 0.4) * 0.12
    for t in r.exponential(0.32, 95):
        poner(x, grano(r.uniform(0.002, 0.012), 1200, 10000, r), min(t, d - 0.05), r.pareto(2.4) * 0.3 + 0.06)
    return np.tanh(x)


# ------------------------------------------------------------ cuerpos y voces
@sonido(0.5)
def respiro(r):
    """Toma aire de golpe, sin gritar."""
    u = 0.55
    s = formantes(rosa(u, r, 0.2), (900, 1700, 3000), (350, 450, 700)) * np.linspace(0, 1, S(u)) ** 0.7
    return s * np.clip((u - T(u)) / 0.07, 0, 1)


@sonido(0.4)
def exhala(r):
    u = 1.7
    return formantes(rosa(u, r, 0.5), (550, 1200, 2500), (250, 350, 600)) * env(u, 0.25, 0.6)


@sonido(0.4)
def sorbo(r):
    u = 0.75
    x = banda(rosa(u, r, 0.2), 1400, 5200) * lenta(u, r, 34, 0.1, 1) ** 1.5 * np.linspace(0.2, 1, S(u))
    x *= np.clip((u - T(u)) / 0.04, 0, 1)
    y = np.zeros(S(1.4))
    poner(y, x, 0)
    t = T(0.09)
    poner(y, np.sin(fase(260 - 900 * t)) * env(0.09, 0.01, 0.022), 0.95, 0.5)
    return y


@sonido(0.45)
def risa(r):
    """Una risa corta, por la nariz primero."""
    x = np.zeros(S(1.7))
    poner(x, banda(rosa(0.16, r, 0.3), 900, 4500) * env(0.16, 0.01, 0.05), 0, 0.5)
    t = 0.24
    for k in range(5):
        u = 0.115
        f = 235 * (1.10 - 0.055 * k)
        s = formantes(glotis(f * np.linspace(1.05, 0.92, S(u)), u, r, 0.35), (720, 1250, 2700)) * campana(u, 0.7)
        poner(x, s / np.abs(s).max(), t, 0.85 - 0.13 * k)
        t += 0.175 + 0.012 * k
    return sala(x, r, 0.5, 0.15, 3000)


NOTAS = (74, 71, 76, 78)      # re, si, mi, fa sostenido: se queda pidiendo el sol
RITMO = (0.42, 0.30, 0.42, 1.05)


@sonido(0.5)
def silbido(r):
    x = np.zeros(S(3.4))
    f = []
    for k, u in zip(NOTAS, RITMO):
        f.append(np.full(S(u), 440 * 2 ** ((k + 12 - 69) / 12)))
    f = np.concatenate(f)
    w = S(0.05)
    f = np.convolve(np.pad(f, w, "edge"), np.hanning(2 * w + 1) / np.hanning(2 * w + 1).sum(), "valid")[:len(f)]
    t = np.arange(len(f)) / FS
    f = f * (1 + 0.007 * np.sin(2 * np.pi * 5.6 * t) * np.clip((t - 1.3) / 0.4, 0, 1))
    a = np.clip(t / 0.05, 0, 1) * np.clip((t[-1] - t) / 0.35, 0, 1) * (0.85 + 0.15 * lenta(len(f) / FS, r, 7)[:len(f)])
    c = 0.0
    for u in RITMO[:-1]:
        c += u
        a *= 1 - 0.45 * np.exp(-((t - c) / 0.028) ** 2)
    s = np.sin(fase(f)) + 0.06 * np.sin(2 * fase(f))
    s += 0.25 * banda(r.standard_normal(len(f)), 1500, 5000) * 0.35
    poner(x, s * a, 0.05)
    return sala(x, r, 1.9, 0.5, 3200)


@sonido(0.45)
def tarareo(r):
    d = sum(RITMO) * 1.35
    f = np.concatenate([np.full(S(u * 1.35), 440 * 2 ** ((k - 12 - 69) / 12)) for k, u in zip(NOTAS, RITMO)])
    w = S(0.07)
    f = np.convolve(np.pad(f, w, "edge"), np.hanning(2 * w + 1) / np.hanning(2 * w + 1).sum(), "valid")[:len(f)]
    t = np.arange(len(f)) / FS
    f = f * (1 + 0.006 * np.sin(2 * np.pi * 5.0 * t) * np.clip((t - 1.6) / 0.5, 0, 1))
    p = fase(f)
    s = sum(np.sin(k * p) / k ** 1.7 for k in range(1, 9))
    s = bajo(s, 900) + 0.35 * banda(s, 220, 340, 1)
    a = np.clip(t / 0.08, 0, 1) * np.clip((t[-1] - t) / 0.4, 0, 1)
    c = 0.0
    for u in RITMO[:-1]:
        c += u * 1.35
        a *= 1 - 0.35 * np.exp(-((t - c) / 0.05) ** 2)
    return sala(s * a + 0.01 * banda(r.standard_normal(len(f)), 500, 3000) * a, r, 0.5, 0.12, 1800)


@sonido(0.4)
def eco(r):
    """La cola de un grito lejano, sin palabras."""
    x = np.zeros(S(2.8))
    s = formantes(glotis(300 * np.linspace(1.1, 0.8, S(0.5)), 0.5, r, 0.1), (600, 1100, 2400)) * campana(0.5)
    for k in range(4):
        poner(x, bajo(s, 1500 - 280 * k), k * 0.42, 0.7 ** (k * 1.6))
    return sala(x, r, 2.2, 0.8, 1500)


# ------------------------------------------------------------ hongos, musgo, desayuno
def _cinta(r):
    """Cinta que se despega: chasquidos muy juntos que suben un poco."""
    d = r.uniform(0.10, 0.19)
    x = np.zeros(S(d + 0.03))
    t = 0.0
    while t < d:
        poner(x, grano(0.004, 1600 + 1600 * t / d, 9000, r, 0.0009), t, r.uniform(0.3, 1.0) * np.sin(np.pi * min(t / d + 0.08, 1)))
        t += r.uniform(0.0016, 0.0050)
    return x


for _i in (1, 2, 3, 4):
    TODOS["cinta_%d" % _i] = (lambda r: _cinta(r), 0.45, 0.0)


@sonido(0.4)
def musgo(r):
    d = 1.0
    x = banda(rosa(d, r, 0.8), 180, 1400) * campana(d, 1.2) * lenta(d, r, 14, 0.3, 1)
    for t in r.uniform(0.1, 0.8, 24):
        poner(x, grano(0.02, 300, 1800, r), t, r.uniform(0.2, 1.0))
    return x


@sonido(0.5)
def cafetera(r):
    """La tapa, el metal, y el café que empieza a borbotear."""
    d = 3.4
    x = np.zeros(S(d))
    for t0, g in ((0, 1.0), (0.09, 0.6)):
        t = T(0.4)
        poner(x, sum(a * np.sin(2 * np.pi * f * t) * np.exp(-t / c) for f, a, c in ((830, 0.5, 0.05), (2140, 0.4, 0.07), (3650, 0.2, 0.04))), t0, g)
    t = 0.7
    while t < d - 0.2:
        u = r.uniform(0.04, 0.09)
        tt = T(u)
        poner(x, np.sin(fase(r.uniform(180, 420) * (1 + 1.2 * tt / u))) * campana(u), t, 0.32 * r.uniform(0.4, 1) * min(1, (t - 0.6)))
        t += r.exponential(0.09) + 0.02
    return x


@sonido(0.5)
def servir(r):
    d = 2.6
    x = np.zeros(S(d))
    f = np.linspace(500, 1150, S(2.1))       # la taza se llena y el tono sube
    ch = rosa(2.1, r, 0.5)
    y = np.zeros(len(ch))
    b = 6
    for k in range(b):
        i0, i1 = len(ch) * k // b, len(ch) * (k + 1) // b
        c = f[(i0 + i1) // 2]
        z = banda(ch, c * 0.75, c * 1.35, 1)
        w = np.interp(np.arange(len(ch)), [i0 - S(0.15), i0, i1, i1 + S(0.15)], [0, 1, 1, 0], left=0, right=0)
        y += z * w
    y += 0.25 * banda(ch, 1800, 6000)
    poner(x, y * np.clip(T(2.1) / 0.12, 0, 1) * np.clip((2.1 - T(2.1)) / 0.25, 0, 1) * lenta(2.1, r, 13, 0.6, 1), 0)
    for t in (2.2, 2.38):
        poner(x, np.sin(fase(900 + 2500 * T(0.05))) * env(0.05, 0.001, 0.010), t, 0.5)
    return x


def _raspado(r):
    """La navaja limpiando el pie de un hongo."""
    u = r.uniform(0.24, 0.34)
    x = banda(rosa(u, r, 0.2), 1500, 6500) * campana(u, 0.8) * lenta(u, r, 60, 0.35, 1)
    y = np.zeros(S(0.5))
    poner(y, x, 0)
    poner(y, grano(0.02, 700, 4000, r, 0.004), u + 0.01, 0.5 * np.abs(x).max())
    return y


for _i in (1, 2, 3):
    TODOS["raspado_%d" % _i] = (lambda r: _raspado(r), 0.4, 0.0)


# ------------------------------------------------------------ segunda parte: el soplo, la carretera, el teléfono
@sonido(0.6, 0.0)
def aliento(r):
    """Dos respiraciones de once segundos: entra, sale, espera. Tan grave que parece el viento. El lazo cierra solo."""
    u = 11.0
    x = np.zeros(S(2 * u))
    t = T(u)
    curva = np.where(t < 4.2, np.sin(np.pi / 2 * np.clip(t / 4.2, 0, 1)) ** 2 * np.clip((4.6 - t) / 0.4, 0, 1), 0) * 0.55
    sale = np.clip((t - 4.9) / 0.9, 0, 1) * np.exp(-np.clip(t - 5.8, 0, None) / 1.5)
    for k in range(2):
        a = banda(rosa(u, r), 55, 240) + 0.35 * banda(rosa(u, r, 0.7), 300, 760)
        b = banda(rosa(u, r), 40, 170) + 0.22 * banda(rosa(u, r, 0.7), 240, 560)
        q = np.sin(2 * np.pi * 31.5 * t) * 0.8 + np.sin(2 * np.pi * 47.0 * t + 1) * 0.35
        poner(x, a * curva + b * sale * 1.5 + q * (curva * 0.3 + sale) * 0.9, k * u)
    return x


@sonido(0.55, 1.5)
def motor(r):
    """Camioneta vieja en ralentí."""
    d = 12.0
    t = T(d)
    f = 23.0 * (1 + 0.02 * (lenta(d, r, 0.8) - 0.5) + 0.012 * np.sin(2 * np.pi * 0.9 * t))
    p = fase(f)
    x = sum(np.sin(k * p + k * k) / k ** 0.8 * (1 if k % 4 else 1.7) for k in range(1, 16))
    x = bajo(x, 330) * (1 + 0.22 * np.sin(p / 4))
    x += banda(rosa(d, r), 90, 700) * 1.1 * (0.6 + 0.4 * np.clip(np.sin(p), 0, 1))
    x += banda(rosa(d, r, 0.4), 2500, 6000) * 0.05 * np.clip(np.sin(p / 2), 0, 1) ** 3
    return x


@sonido(0.7)
def se_va(r):
    """Arranca, mete primera y se pierde por la carretera."""
    d = 15.0
    t = T(d)
    f = np.interp(t, [0, 0.9, 1.0, 1.4, 2.3, 5.0, 5.4, 9.5, 10.0, 15], [9, 9, 26, 24, 27, 58, 38, 66, 44, 52])
    p = fase(f * (1 + 0.01 * (lenta(d, r, 3) - 0.5)))
    x = sum(np.sin(k * p + k) / k ** 0.75 for k in range(1, 18))
    x = bajo(x, 480) + banda(rosa(d, r), 90, 900) * 1.4
    x *= np.interp(t, [0, 0.04, 0.9, 1.05, 2.3, 5.0, 9, 15], [0, 0.5, 0.45, 1.0, 0.85, 0.8, 0.22, 0])
    x *= np.where(t < 0.9, 0.5 + 0.5 * np.sign(np.sin(2 * np.pi * 9 * t)) * 0.7, 1)
    g = banda(rosa(d, r, 0.4), 700, 5000) * np.interp(t, [0, 2.4, 3.2, 6, 11], [0, 0, 1, 0.5, 0])
    return x + g * 0.8


def _telefono(x):
    return banda(np.tanh(x * 1.6), 340, 3200, 3)


@sonido(0.5)
def descolgar(r):
    x = np.zeros(S(1.9))
    poner(x, grano(0.05, 500, 4000, r, 0.010), 0, 1.4)
    poner(x, grano(0.04, 900, 5000, r, 0.006), 0.12, 0.8)
    t = T(1.35)
    poner(x, _telefono(np.sin(2 * np.pi * 350 * t) + np.sin(2 * np.pi * 440 * t)) * 0.28 * np.clip(t / 0.02, 0, 1), 0.5)
    return x


@sonido(0.5)
def colgar(r):
    x = np.zeros(S(0.5))
    poner(x, grano(0.07, 300, 3000, r, 0.014), 0, 1.5)
    poner(x, np.sin(2 * np.pi * 1720 * T(0.3)) * env(0.3, 0.001, 0.06), 0.01, 0.25)
    poner(x, grano(0.04, 700, 4000, r, 0.007), 0.10, 0.7)
    return x


@sonido(0.45)
def voz_hora(r):
    """Una voz grabada por teléfono: se le entiende la música, no las palabras."""
    x = np.zeros(S(3.4))
    vocal = [(700, 1200, 2500), (480, 1900, 2600), (330, 2200, 2900), (500, 950, 2500), (360, 800, 2400)]
    tt = 0.05
    for k, (v, u, f) in enumerate(zip([0, 2, 3, 3, 1, 0, 3, 0, 4, 0, 1, 3, 4, 3], [.13, .11, .16, .12, .17, .14, .12, .15, .14, .24, .13, .13, .15, .30], [205, 210, 215, 212, 208, 206, 214, 210, 220, 236, 214, 206, 200, 182])):
        s = formantes(glotis(np.linspace(f, f * 0.96, S(u)), u, r, 0.10), vocal[v]) * campana(u, 0.45)
        poner(x, s / np.abs(s).max(), tt, 0.8)
        if k % 3 == 1:
            poner(x, grano(0.05, 1800, 5000, r, 0.02), tt - 0.03, 0.25)
        tt += u + (0.12 if k in (3, 7) else 0.035)
    return _telefono(x + 0.02 * blanco(3.4, r)[:len(x)])


@sonido(0.4)
def tono(r):
    t = T(0.85)
    return _telefono(np.sin(2 * np.pi * 1000 * t)) * np.clip(t / 0.006, 0, 1) * np.clip((0.80 - t) / 0.01, 0, 1)


@sonido(0.6)
def agua(r):
    """Agua del lago, con las dos manos, en una cara."""
    x = np.zeros(S(1.5))
    poner(x, banda(rosa(0.5, r, 0.4), 500, 7000) * env(0.5, 0.02, 0.10), 0.05, 1.0)
    for t in np.sort(r.uniform(0.05, 1.1, 60)):
        u = r.uniform(0.02, 0.06)
        q = T(u)
        poner(x, np.sin(fase(r.uniform(600, 2400) * (1 + 0.6 * q / u))) * env(u, 0.001, u / 5), t, r.uniform(0.1, 0.7) * np.exp(-t / 0.45))
    return x


@sonido(0.4)
def bostezo(r):
    u = 1.7
    t = T(u)
    f = np.interp(t, [0, 0.5, 0.9, 1.7], [230, 285, 270, 165])
    a, b = formantes(glotis(f, u, r, 0.35), (560, 1050, 2500)), formantes(glotis(f, u, r, 0.35), (820, 1250, 2700))
    m = np.clip(np.sin(np.pi * t / u), 0, 1)
    return sala((a * (1 - m) + b * m) * np.interp(t, [0, 0.35, 1.0, 1.7], [0, 0.6, 1, 0]), r, 0.4, 0.1, 2600)


@sonido(0.55)
def caja(r):
    """Una caja de madera que se apoya, con hongos adentro."""
    x = np.zeros(S(0.8))
    poner(x, bajo(blanco(0.12, r), 260) * env(0.12, 0.002, 0.028), 0, 4)
    poner(x, grano(0.10, 300, 2600, r, 0.02), 0, 1.2)
    for t in r.uniform(0.03, 0.4, 14):
        poner(x, bajo(blanco(0.05, r), 700) * env(0.05, 0.002, 0.010), t, r.uniform(0.2, 0.9) * np.exp(-t / 0.18))
    return x


@sonido(0.75)
def se_acuesta(r):
    """El bosque entero que se inclina: pasto, ramas, tela. Y después, nada."""
    d = 7.0
    t = T(d)
    a = np.interp(t, [0, 2.6, 4.4, 5.2, 7.0], [0, 0.35, 1.0, 0.30, 0])
    x = banda(rosa(d, r), 60, 380) * a ** 1.2 + banda(rosa(d, r, 0.5), 900, 6500) * a ** 2 * 0.35 * lenta(d, r, 14, 0.5, 1)
    x += np.sin(fase(np.interp(t, [0, 4.6, 7], [34, 27, 22]))) * a * 1.1
    for q in np.sort(r.uniform(1.0, 5.0, 40)):
        poner(x, grano(r.uniform(0.03, 0.12), 200, 1500, r, 0.02), q, r.uniform(0.2, 1.1) * a[int(q * FS)])
    return x


@sonido(0.5, 2.0)
def notas_lentas(r):
    """Las cuatro notas de Dee, ocho veces más despacio y dos octavas abajo. No se reconocen; se sienten conocidas."""
    d = 30.0
    x = np.zeros(S(d))
    for i, k in enumerate(NOTAS[:4]):
        u = 9.0
        f = 440 * 2 ** ((k - 24 - 69) / 12)
        s = sum(np.sin(2 * np.pi * f * h * T(u) * (1 + 0.0007 * (h % 3)) + h) / h ** 1.9 for h in range(1, 7))
        poner(x, s * campana(u, 1.3) + 0.10 * banda(rosa(u, r), f * 0.9, f * 2.2) * campana(u, 1.6), i * 7.0)
    return sala(bajo(x, 420), r, 3.0, 0.6, 700)[:S(d)]


def _paso_en(r, que):
    x = np.zeros(S(0.40))
    if que == "asfalto":
        poner(x, bajo(blanco(0.07, r), 320) * env(0.07, 0.002, 0.012), 0, 2.6)
        poner(x, grano(0.05, 1200, 6500, r, 0.010), 0.004, 0.8)
        poner(x, banda(rosa(0.12, r, 0.3), 1800, 7000) * campana(0.12), 0.05, 0.10)
    elif que == "musgo":
        poner(x, bajo(blanco(0.16, r), 110) * env(0.16, 0.015, 0.045), 0, 3.4)
        poner(x, banda(rosa(0.22, r), 250, 1500) * campana(0.22, 1.5), 0.02, 0.10)
    elif que == "ceniza":
        poner(x, bajo(blanco(0.10, r), 170) * env(0.10, 0.006, 0.025), 0, 2.2)
        poner(x, banda(rosa(0.26, r, 0.4), 1500, 9000) * env(0.26, 0.02, 0.06), 0, 0.34)
        for t in r.uniform(0, 0.18, 7):
            poner(x, grano(0.012, 1500, 7000, r), t, r.uniform(0.3, 0.9))
    elif que == "roca":
        poner(x, bajo(blanco(0.05, r), 500) * env(0.05, 0.001, 0.008), 0, 2.4)
        for t in r.uniform(0.0, 0.22, 12):
            poner(x, grano(r.uniform(0.004, 0.02), 1300, 8000, r), t, r.uniform(0.2, 1.0) * np.exp(-t / 0.10))
    else:                            # tablas del porche
        poner(x, bajo(blanco(0.12, r), 220) * env(0.12, 0.002, 0.030), 0, 3.0)
        poner(x, np.sin(fase(150 - 200 * T(0.14))) * env(0.14, 0.002, 0.035), 0, 0.6)
        poner(x, grano(0.04, 700, 3500, r, 0.008), 0, 0.6)
    return x


for _q in ("asfalto", "musgo", "ceniza", "roca", "tablas"):
    for _i in (1, 2, 3):
        TODOS["paso_%s_%d" % (_q, _i)] = ((lambda q: lambda r: _paso_en(r, q))(_q), 0.5, 0.0)


# ------------------------------------------------------------
def guardar(nombre):
    fn, pico, lazo = TODOS[nombre]
    r = np.random.default_rng(zlib.crc32(nombre.encode()))
    x = np.nan_to_num(fn(r))
    canales = 1 if x.ndim == 1 else x.shape[1]
    if lazo:                                  # el final se funde con el principio
        k = S(lazo)
        u = np.linspace(0, np.pi / 2, k)
        u = u if canales == 1 else u[:, None]
        cab, cola = x[:k] * np.sin(u), x[-k:] * np.cos(u)
        x = np.concatenate([cab + cola, x[k:-k]])
    elif nombre != "radio":
        k = min(S(0.006), len(x) // 4)
        x[-k:] *= np.linspace(1, 0, k) if canales == 1 else np.linspace(1, 0, k)[:, None]
    x = x - x.mean(0)
    x *= pico / np.abs(x).max()
    os.makedirs(SALIDA, exist_ok=True)
    p = subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(FS), "-ac", str(canales), "-i", "-", "-c:a", "libvorbis", "-q:a", "4",
                        os.path.join(SALIDA, nombre + ".ogg")], input=x.astype(np.float32).tobytes(), capture_output=True)
    if p.returncode:
        sys.exit(p.stderr.decode())
    rms = 20 * np.log10(np.sqrt((x ** 2).mean()) + 1e-9)
    corte = np.abs(x[0] - x[-1]).max() / (np.abs(np.diff(x, axis=0)).max() + 1e-9) if lazo or nombre == "radio" else 0
    print(f"[sonido] {nombre:16s} {len(x) / FS:6.2f} s  pico {np.abs(x).max():.2f}  medio {rms:6.1f} dB" + (f"  salto del lazo {corte:.2f}" if corte else ""))


if __name__ == "__main__":
    from concurrent.futures import ProcessPoolExecutor
    sys.path.insert(0, AQUI)
    import sintesis, miedo                    # miedo.py agrega los suyos y rehace algunos ambientes
    que = sorted(miedo.MIEDO) if sys.argv[1:] == ["miedo"] else sys.argv[1:] or sorted(sintesis.TODOS)
    with ProcessPoolExecutor(4) as ex:
        list(ex.map(sintesis.guardar, que))
