"""Los sonidos del miedo, y los ambientes rehechos en estéreo. Todo sintetizado, como en sintesis.py, que los guarda.
Lo áspero va entre 30 y 80 golpes por segundo: es lo que el oído reconoce como alarma antes de saber qué es."""
from sintesis import *
from sintesis import TODOS, NOTAS

def nota(k, sube=0):
    return 440 * 2 ** ((k + sube - 69) / 12)


def dos(fn):
    """Dos orejas: el mismo sonido con otro azar en cada una."""
    def g(r):
        return np.stack([fn(r), fn(r)], 1)
    return g


def pan(x, donde):
    """donde: -1 izquierda, 1 derecha. Con un poco de atraso en la oreja de lejos."""
    a = (donde + 1) * np.pi / 4
    n = int(abs(donde) * 0.0006 * FS)
    i, d = x * np.cos(a), x * np.sin(a)
    if n:
        lejos = np.concatenate([np.zeros(n), (d if donde < 0 else i)[:-n]])
        return np.stack([i, lejos] if donde < 0 else [lejos, d], 1)
    return np.stack([i, d], 1)


def sala2(x, r, seg=1.6, mezcla=0.35, brillo=2600):
    a = sala(x if x.ndim == 1 else x[:, 0], r, seg, mezcla, brillo)
    b = sala(x if x.ndim == 1 else x[:, 1], r, seg, mezcla, brillo)
    return np.stack([a, b], 1)


def aspero(d, r, f=52, hondo=0.8):
    return 1 - hondo * (0.5 + 0.5 * np.sin(fase(f * (1 + 0.10 * (lenta(d, r, 5) - 0.5)))))


def sierra(f):
    p = fase(f) / (2 * np.pi) % 1
    return 2 * p - 1


# ------------------------------------------------------------ ambientes rehechos
@sonido(0.5, 3.0)
def viento(r):
    d = 33.0
    fuerza = lenta(d, r, 0.10, 0.10, 1.0) ** 1.5          # las rachas llegan a las dos orejas; el detalle no
    def oreja():
        x = np.zeros(S(d))
        for a, b, f, g in ((60, 210, 0.15, 1.0), (200, 560, 0.24, 0.72), (520, 1400, 0.36, 0.32), (1700, 5600, 0.45, 0.16)):
            x += banda(rosa(d, r), a, b) * (0.35 * lenta(d, r, f, 0.1, 1.0) + 0.65 * fuerza) * g
        silba = lenta(d, r, 0.3, 330, 470)               # entre las ramas, apenas una nota
        ruido = rosa(d, r, 0.3)
        x += banda(ruido, 340, 460, 3) * np.clip(fuerza - 0.45, 0, 1) ** 1.5 * 0.55
        return x
    x = np.stack([oreja(), oreja()], 1)
    for t, p in ((6.0, -0.6), (15.5, 0.8), (24.0, -0.2)):   # un tronco que se queja
        u = 1.3
        f = np.interp(T(u), [0, 0.5, 1.3], [92, 118, 84]) * (1 + 0.05 * np.sin(fase(17 * np.ones(S(u)))))
        q = banda(np.sign(np.sin(fase(f))) * aspero(u, r, 31, 0.9), 180, 1300) * campana(u, 1.6)
        poner2(x, pan(q / np.abs(q).max(), p), t, 0.10)
    return x


def poner2(x, y, t, g=1.0):
    i = S(t); n = min(len(y), len(x) - i)
    if n > 0:
        x[i:i + n] += y[:n] * g


@sonido(0.36, 1.5)
def grillos(r):
    d = 19.0
    x = np.zeros((S(d), 2))
    for f, per, n, g, des, p in ((4180, 0.78, 3, 1.0, 0.0, -0.5), (4520, 1.04, 4, 0.55, 0.31, 0.7), (3890, 0.63, 2, 0.40, 0.17, 0.1), (4870, 1.55, 5, 0.25, 0.7, -0.9), (4350, 0.91, 3, 0.30, 0.5, 0.95)):
        c = np.zeros(S(d)); t0 = des
        while t0 < d:
            fu = 0.75 + 0.25 * r.random()
            for k in range(n):
                poner(c, np.sin(2 * np.pi * f * (1 + 0.004 * r.normal()) * T(0.021)) * campana(0.021, 1.2), t0 + k * 0.034, g * fu * (0.8 + 0.2 * k / n))
            t0 += per * (1 + 0.05 * r.normal())
        x += pan(c, p)
    h = np.stack([rosa(d, r), rosa(d, r)], 1)
    x += 0.020 * np.stack([banda(h[:, 0], 1500, 6000), banda(h[:, 1], 1500, 6000)], 1)
    return sala2(x, r, 1.2, 0.30, 5200)[:S(d)]


@sonido(0.6, 2.0)
def fogata(r):
    d = 24.0
    x = np.stack([banda(rosa(d, r), 60, 420) * lenta(d, r, 1.6, 0.4, 1.0) * 0.20 + banda(rosa(d, r), 900, 5000) * lenta(d, r, 2.4, 0.0, 1.0) ** 2 * 0.05 for _ in range(2)], 1)
    for t in np.cumsum(r.exponential(0.095, 240)):
        u = r.uniform(0.004, 0.022)
        poner2(x, pan(grano(u, r.uniform(700, 2500), r.uniform(3500, 9000), r), r.uniform(-0.45, 0.45)), t, r.pareto(2.6) * 0.16 + 0.03)
    for t in np.cumsum(r.exponential(2.6, 9)):
        poner2(x, pan(grano(0.05, 300, 3200, r, 0.012), r.uniform(-0.3, 0.3)), t, r.uniform(0.5, 1.0))
    return np.tanh(x * 1.1)


@sonido(0.5, 1.5)
def lluvia(r):
    d = 15.0
    x = np.stack([banda(rosa(d, r, 0.45), 400, 11000) * lenta(d, r, 0.3, 0.75, 1.0) for _ in range(2)], 1)
    for t in r.uniform(0, d, 700):
        poner2(x, pan(grano(r.uniform(0.003, 0.012), 1200, 9000, r), r.uniform(-1, 1)), t, r.uniform(0.4, 2.4))
    return x


# ------------------------------------------------------------ voces
def boca_cerrada(f, d, r, aire=0.05):
    """Alguien que tararea sin abrir la boca, muy cerca."""
    f = f * (1 + 0.006 * np.sin(fase(4.7 * np.ones(S(d)))) * np.clip(T(d) / 0.5, 0, 1) + 0.010 * (lenta(d, r, 7) - 0.5))
    x = glotis(f, d, r, 0.01)
    y = banda(x, 90, 420, 1) + 0.40 * banda(x, 850, 1250, 1) + 0.10 * banda(x, 2000, 2700, 1)
    return y / np.abs(y).max() + aire * banda(rosa(d, r, 0.3), 1200, 5000)


def melodia(r, notas, sube=0, dur=0.62, aire=0.04):
    tot = 0.5 + sum(dur * k for _, k in notas) + 1.2
    f = np.zeros(S(tot)); a = np.zeros(S(tot)); t = 0.42
    for i, (k, l) in enumerate(notas):
        n0, n1 = S(t), S(t + dur * l)
        f[n0:n1] = nota(k, sube)
        a[n0:n1] = np.clip(np.minimum(np.linspace(0, 6, n1 - n0), np.linspace(5, 0.25, n1 - n0)), 0, 1)
        t += dur * l
    f[:S(0.42)] = nota(notas[0][0], sube); f[f == 0] = nota(notas[-1][0], sube)
    f = np.exp(sosfiltfilt(butter(1, 7, "low", fs=FS, output="sos"), np.log(f)))        # se desliza de una a otra
    a = sosfiltfilt(butter(1, 16, "low", fs=FS, output="sos"), a)
    x = boca_cerrada(f, tot, r, aire)[:S(tot)] * np.clip(a, 0, 1)
    ins = banda(rosa(0.40, r, 0.2), 900, 4200) * np.linspace(0, 1, S(0.40)) ** 1.5 * np.clip((0.40 - T(0.40)) / 0.05, 0, 1)
    poner(x, ins / np.abs(ins).max(), 0.0, 0.10)
    return x


CUATRO = [(NOTAS[0], 1.0), (NOTAS[1], 1.0), (NOTAS[2], 1.4), (NOTAS[3], 2.3)]

@sonido(0.6)
def tarareo(r):
    """Cuatro notas. La quinta falta."""
    return sala(melodia(r, CUATRO), r, 1.3, 0.18, 2400)


@sonido(0.6)
def tarareo_fin(r):
    """Por única vez, entera."""
    return sala(melodia(r, CUATRO[:3] + [(NOTAS[3], 1.6), (79, 3.4)], -12, 0.74), r, 1.8, 0.24, 2200)


@sonido(0.65)
def tarareo_grave(r):
    """La misma melodía, una octava abajo y sin apuro. No es Dee."""
    return sala(melodia(r, CUATRO, -12, 0.80, 0.07), r, 1.7, 0.22, 1900)


def respiracion(r, d, entra=2.7, espera=0.7, sale=3.9, brillo=1.0, ronca=0.5):
    x = np.zeros(S(d))
    t = T(entra)
    n = rosa(entra, r, 0.45)
    a = banda(n, 380, 1300 * brillo) + 0.5 * banda(n, 1500, 3300 * brillo)
    a *= np.sin(np.pi * np.clip(t / entra, 0, 1) ** 1.5) ** 1.1 * (1 - ronca + ronca * aspero(entra, r, 41, 0.95))
    poner(x, a, 0.3)
    t = T(sale)
    n = rosa(sale, r, 0.7)
    b = banda(n, 200, 850 * brillo) + 0.35 * banda(n, 900, 2300 * brillo)
    b *= np.clip(t / 0.35, 0, 1) * np.exp(-t / (sale * 0.38))
    fr = np.sign(np.sin(fase(np.interp(t, [0, sale], [58, 37]) * (1 + 0.2 * (lenta(sale, r, 12) - 0.5)))))      # la garganta, apenas
    b += banda(fr, 120, 900, 1) * np.exp(-((t - 0.9) / 0.7) ** 2) * 0.55 * ronca * np.abs(b).max()
    poner(x, b, 0.3 + entra + espera, 0.95)
    return x


@sonido(0.6, 0.4)
def respira_quien(r):
    """Quien arropa, de cerca. Once segundos: como el bosque."""
    x = np.concatenate([respiracion(r, 11.0), respiracion(r, 11.0, 2.9, 0.6, 4.1)])
    return np.concatenate([x, x[:S(0.4)]])


@sonido(0.5, 0.4)
def respiran(r):
    """Muchos dormidos que respiran a la vez."""
    d = 11.0
    x = np.zeros((S(2 * d), 2))
    for k in range(7):
        for v_ in range(2):
            y = respiracion(r, d - 0.4, 2.7 + r.uniform(-0.1, 0.1), 0.7, 3.9, r.uniform(0.75, 1.25), 0.25)
            poner2(x, pan(y / np.abs(y).max(), r.uniform(-1, 1)), v_ * d + r.uniform(0, 0.16), r.uniform(0.3, 1.0))
    x = sala2(x, r, 0.9, 0.15, 1800)[:S(2 * d)]
    return np.concatenate([x, x[:S(0.4)]])


@sonido(0.5)
def toma_aire(r):
    u = 0.42
    s = formantes(rosa(u, r, 0.2), (700, 1500, 2900), (350, 450, 700)) * np.linspace(0, 1, S(u)) ** 1.2 * np.clip((u - T(u)) / 0.03, 0, 1)
    return np.concatenate([s, np.zeros(S(0.05))])


@sonido(0.6)
def suelta_aire(r):
    u = 1.5
    t = T(u)
    x = formantes(rosa(u, r, 0.4), (520, 1250, 2600), (280, 380, 700)) * np.clip(t / 0.03, 0, 1) * np.exp(-t / 0.33)
    poner(x, formantes(rosa(0.35, r, 0.2), (800, 1700, 3000), (350, 450, 700)) * campana(0.35), 0.85, 0.55)
    return x


@sonido(0.75)
def oyo(r):
    """Oyó algo: aspira por la nariz, corto, y le truena el cuello."""
    x = np.zeros(S(1.1))
    u = 0.32
    n = banda(rosa(u, r, 0.2), 900, 3800) * np.linspace(0.1, 1, S(u)) ** 1.5 * np.clip((u - T(u)) / 0.02, 0, 1) * aspero(u, r, 63, 0.7)
    poner(x, n / np.abs(n).max(), 0.0, 0.7)
    for t, g in ((0.46, 1.0), (0.505, 0.6), (0.60, 0.8), (0.63, 0.4)):
        poner(x, grano(0.020, 500, 3400, r, 0.0035) + 0.7 * np.sin(2 * np.pi * 190 * T(0.020)) * env(0.020, 0.001, 0.005), t, g * 0.45)
    return sala(x, r, 0.7, 0.2, 2600)


# ------------------------------------------------------------ cuerpo y tela
def _descalzo(r):
    x = np.zeros(S(0.60))
    poner(x, bajo(blanco(0.18, r), 95) * env(0.18, 0.010, 0.040), 0, 4.2)                       # el talón, pesado
    poner(x, banda(blanco(0.05, r), 300, 1500) * env(0.05, 0.003, 0.012), 0.02, 0.30)          # la piel
    poner(x, bajo(blanco(0.12, r), 180) * env(0.12, 0.010, 0.030), 0.13, 1.5)                    # los dedos, después
    for t in np.sort(r.uniform(0.03, 0.34, 17)):
        poner(x, grano(r.uniform(0.003, 0.012), 900, r.uniform(3000, 6500), r), t, r.uniform(0.05, 0.45) * np.exp(-t / 0.16))
    return x


for _i in (1, 2, 3, 4):
    TODOS["descalzo_%d" % _i] = (_descalzo, 0.6, 0.0)


def _cobija(r):
    u = r.uniform(0.95, 1.25)
    x = (banda(rosa(u, r, 0.8), 110, 900) + 0.35 * banda(rosa(u, r, 0.4), 900, 3600)) * lenta(u, r, 9, 0.05, 1) ** 1.6 * campana(u, 0.7)
    y = np.concatenate([x / np.abs(x).max(), np.zeros(S(0.55))])
    for k in range(2):         # dos palmaditas
        poner(y, bajo(blanco(0.10, r), 210) * env(0.10, 0.004, 0.022), u - 0.05 + k * 0.26, 1.2 - 0.3 * k)
    return y


for _i in (1, 2, 3):
    TODOS["cobija_%d" % _i] = (_cobija, 0.55, 0.0)


@sonido(0.8, 0.0)
def latido(r):
    """Dos latidos y su hueco, en lazo."""
    d = 1.70
    x = np.zeros(S(d))
    for t0 in (0.02, 0.87):
        for t, f, g in ((0.0, 62, 1.0), (0.20, 48, 0.7)):
            u = 0.17
            poner(x, np.sin(fase(f * np.exp(-T(u) * 4))) * env(u, 0.008, 0.045), t0 + t, g)
    return bajo(x, 180)


def _rama(r):
    x = np.zeros(S(0.5))
    for t in np.sort(r.uniform(0, 0.09, 5)):
        poner(x, grano(r.uniform(0.006, 0.03), 350, 4200, r, 0.006), t, r.uniform(0.4, 1.0))
    poner(x, bajo(blanco(0.12, r), 240) * env(0.12, 0.002, 0.03), 0.02, 1.6)
    return sala(x, r, 1.6, 0.5, 2200)


for _i in (1, 2, 3):
    TODOS["rama_%d" % _i] = (_rama, 0.7, 0.0)


@sonido(0.5)
def buho(r):
    x = np.zeros(S(3.2))
    for t, u, f in ((0.1, 0.22, 330), (0.55, 0.16, 335), (0.78, 0.55, 322)):
        tt = T(u)
        s = np.sin(fase(f * (1 + 0.03 * np.sin(np.pi * tt / u)))) + 0.15 * np.sin(2 * fase(f * np.ones(S(u))))
        poner(x, s * campana(u, 0.7), t)
    return sala(x, r, 2.4, 0.9, 1400)


# ------------------------------------------------------------ los pasos de quien juega: lo que más se oye en todo el juego
def _apoyo(r, que, g):
    """Un contacto del zapato con el suelo: el peso abajo y lo que se quiebra arriba."""
    x = np.zeros(S(0.42))
    peso = {"hojas": (120, 0.030, 2.6), "asfalto": (260, 0.011, 2.4), "musgo": (95, 0.050, 3.2), "ceniza": (150, 0.028, 2.0), "roca": (420, 0.008, 2.3), "tablas": (190, 0.034, 2.9)}[que]
    poner(x, bajo(blanco(0.16, r), peso[0]) * env(0.16, 0.004 if que in ("asfalto", "roca", "tablas") else 0.010, peso[1]), 0, peso[2] * g)
    if que == "hojas":
        n = int(r.integers(18, 34))
        for t in np.sort(r.exponential(0.050, n)):
            if t < 0.32:
                poner(x, grano(r.uniform(0.002, 0.013), r.uniform(700, 1600), r.uniform(3200, 8500), r), t, r.uniform(0.15, 0.9) * np.exp(-t / 0.11) * g)
        poner(x, banda(rosa(0.24, r, 0.3), 900, 5200) * env(0.24, 0.02, 0.055), 0.0, 0.20 * g)       # la hoja que se aplasta
        if r.random() < 0.4:
            poner(x, grano(0.012, 500, 3800, r, 0.003), r.uniform(0.01, 0.08), 1.1 * g)              # una ramita
    elif que == "asfalto":
        poner(x, grano(0.05, 1100, 6500, r, 0.009), 0.003, 0.75 * g)
        poner(x, banda(rosa(0.12, r, 0.3), 1800, 7000) * campana(0.12), 0.04, 0.10 * g)
        for t in r.uniform(0.0, 0.10, 4):
            poner(x, grano(0.006, 2000, 8000, r), t, 0.3 * g)
        poner(x, banda(rosa(0.10, r), 500, 2600) * campana(0.10, 2), 0.02, 0.16 * g)                # está mojado
    elif que == "musgo":
        poner(x, banda(rosa(0.26, r), 220, 1300) * campana(0.26, 1.6), 0.01, 0.16 * g)
        for t in r.uniform(0.04, 0.24, 5):                                                        # el agua que suelta
            f = r.uniform(380, 900)
            poner(x, np.sin(fase(np.linspace(f, f * 1.5, S(0.018)))) * campana(0.018), t, r.uniform(0.05, 0.16) * g)
    elif que == "ceniza":
        poner(x, banda(rosa(0.26, r, 0.4), 1300, 7500) * env(0.26, 0.018, 0.06), 0, 0.32 * g)
        for t in r.uniform(0, 0.18, 7):
            poner(x, grano(0.012, 1200, 6500, r), t, r.uniform(0.3, 0.9) * g)
    elif que == "roca":
        for t in r.uniform(0.0, 0.20, 11):
            poner(x, grano(r.uniform(0.004, 0.02), 1100, 7500, r), t, r.uniform(0.2, 1.0) * np.exp(-t / 0.09) * g)
    else:
        f = r.uniform(128, 158)
        poner(x, np.sin(fase(f - 180 * T(0.14))) * env(0.14, 0.002, 0.040), 0, 0.65 * g)
        poner(x, grano(0.04, 700, 3500, r, 0.008), 0, 0.55 * g)
        if r.random() < 0.35:                                                                     # la tabla que se queja
            u = 0.26
            q = np.sign(np.sin(fase(np.linspace(210, 290, S(u))))) * aspero(u, r, 38, 0.9)
            poner(x, banda(q, 300, 2200) * campana(u, 1.4), 0.10, 0.10 * g)
    return x


def _pisada(que):
    def f(r):
        x = np.zeros(S(0.58))
        poner(x, _apoyo(r, que, 1.0), 0.0)                                      # el talón
        poner(x, _apoyo(r, que, r.uniform(0.42, 0.66)), r.uniform(0.085, 0.125))    # la punta
        poner(x, banda(rosa(0.20, r, 0.4), 900, 4200) * campana(0.20, 1.5), 0.10, 0.045)      # el pantalón
        k = np.percentile(np.abs(x), 99.2)
        return np.tanh(x / max(k, 1e-6) * 0.9)                                  # parejos entre sí: ninguno salta
    return f


for _q, _n in (("hojas", "paso"), ("asfalto", "paso_asfalto"), ("musgo", "paso_musgo"), ("ceniza", "paso_ceniza"), ("roca", "paso_roca"), ("tablas", "paso_tablas")):
    for _i in range(1, 6):
        TODOS["%s_%d" % (_n, _i)] = (_pisada(_q), 0.5, 0.0)


@sonido(0.55, 0.25)
def jadeo(r):
    """Quien juega, sin aire después de correr. Solo aire, sin voz: puede ser cualquiera."""
    x = np.zeros(S(9.6))
    t0 = 0.05
    while t0 < 9.0:
        e, s = r.uniform(0.34, 0.44), r.uniform(0.42, 0.55)
        a = formantes(rosa(e, r, 0.2), (760, 1550, 2900), (330, 430, 700)) * campana(e, 1.2)
        b = formantes(rosa(s, r, 0.45), (560, 1250, 2500), (260, 380, 650)) * np.clip(T(s) / 0.05, 0, 1) * np.exp(-T(s) / 0.17)
        g = r.uniform(0.8, 1.05)
        poner(x, a / np.abs(a).max(), t0, 0.55 * g)
        poner(x, b / np.abs(b).max(), t0 + e + 0.03, 0.85 * g)
        t0 += e + s + r.uniform(0.02, 0.10)
    return x


# ------------------------------------------------------------ la hora por teléfono
def _decir(texto, vel=118, tono=38):
    """Una voz de máquina de verdad (espeak-ng, si está instalado). Así sonaban: pedazos sueltos, pegados."""
    import shutil, io, wave
    if not shutil.which("espeak-ng"):
        return None
    w = subprocess.run(["espeak-ng", "-v", "es-419+f2", "-s", str(vel), "-p", str(tono), "-g", "2", "--stdout", texto], capture_output=True).stdout
    q = subprocess.run(["ffmpeg", "-v", "error", "-i", "-", "-f", "f32le", "-ac", "1", "-ar", str(FS), "-"], input=w, capture_output=True).stdout
    x = np.frombuffer(q, np.float32).astype(float)
    k = np.where(np.abs(x) > 0.01)[0]
    return x[k[0]:k[-1] + 1] if len(k) else x


HORAS = "la una,las dos,las tres,las cuatro,las cinco,las seis,las siete,las ocho,las nueve,las diez,las once,las doce".split(",")
MINUTOS = ("en punto,uno,dos,tres,cuatro,cinco,seis,siete,ocho,nueve,diez,once,doce,trece,catorce,quince,dieciséis,diecisiete,dieciocho,diecinueve,"
           "veinte,veintiuno,veintidós,veintitrés,veinticuatro,veinticinco,veintiséis,veintisiete,veintiocho,veintinueve").split(",") + ["treinta", "cuarenta", "cincuenta"]


def _pedazo(texto, vel, tono_, g=1.0):
    """Un pedazo de la cinta de la hora: el empalme, la voz, y el filtro del teléfono."""
    def f(r):
        y = _decir(texto, vel, tono_)
        if y is None:
            raise SystemExit("Para la voz de la hora hace falta espeak-ng: bash herramientas/instalar-nube.sh")
        n = len(y)
        t = np.arange(n) / FS
        lloro = np.cumsum(1 + 0.006 * np.sin(2 * np.pi * 0.9 * t + len(texto)) + 0.003 * np.sin(2 * np.pi * 7.3 * t))      # la cinta, gastada
        y = np.interp(lloro, np.arange(n), y, right=0)
        x = np.zeros(n + S(0.10))
        poner(x, grano(0.010, 900, 3000, r), 0, 0.22)
        poner(x, y / np.abs(y).max(), 0.03, g)
        x = banda(np.tanh(x * 1.7), 340, 3200, 3)
        return x / np.abs(x).max() + 0.018 * banda(blanco(len(x) / FS + 0.01, r)[:len(x)], 300, 3200)
    f.__module__ = __name__
    return f


for _n, _a in {"voz_al": ("Al oír el tono", 128, 42), "voz_seran": ("serán", 124, 40), "voz_y": ("y", 118, 36)}.items():
    TODOS[_n] = (_pedazo(*_a), 0.5, 0.0)
for _i, _w in enumerate(HORAS):
    TODOS["voz_h%d" % (_i + 1)] = (_pedazo(_w, 104, 32), 0.5, 0.0)
for _i, _w in enumerate(MINUTOS):
    TODOS["voz_m%d" % (_i if _i < 30 else (_i - 27) * 10)] = (_pedazo(_w, 114, 35), 0.5, 0.0)


# ------------------------------------------------------------ golpes y tensión
@sonido(0.95)
def golpe(r):
    """El susto. Un racimo de cuerdas rasgadas que no afinan, un golpe abajo y el eco del bosque."""
    d = 2.6
    t = T(d)
    x = np.zeros((S(d), 2))
    for k, f in enumerate((233, 247, 311, 329, 415, 466, 622, 659, 932, 1245)):
        g = f * (1 + 0.012 * r.normal()) * np.interp(t, [0, 0.05, 1.2, d], [0.82, 1.0, 0.985, 0.90]) * (1 + 0.006 * np.sin(fase(6.3 * np.ones(S(d)) + k)))
        s = banda(sierra(g), 250, 5200, 1) * aspero(d, r, 44 + 5 * k, 0.75) * np.exp(-t / (0.55 + 0.05 * k)) * np.clip(t / 0.004, 0, 1)
        x += pan(s, (k % 5) / 2.0 - 1) * (0.55 if f > 600 else 0.9)
    b = np.sin(fase(np.interp(t, [0, 0.10, 0.9, d], [105, 58, 36, 30]))) * np.exp(-t / 0.55) * 3.4
    x += np.stack([b, b], 1)
    x += np.stack([banda(blanco(d, r), 300, 7000) * np.exp(-t / 0.035) * 1.6 for _ in range(2)], 1)
    return np.tanh(sala2(x / np.abs(x).max() * 1.5, r, 2.2, 0.40, 3000))


@sonido(0.85)
def golpe_sordo(r):
    """Medio susto: algo se queda quieto donde no había nada."""
    d = 3.2
    t = T(d)
    b = np.sin(fase(np.interp(t, [0, 0.2, d], [74, 41, 33]))) * np.exp(-t / 0.8) * np.clip(t / 0.01, 0, 1)
    x = np.stack([b, b], 1) * 1.2
    for k, f in enumerate((138.6, 146.8, 155.6, 207.6)):
        s = banda(sierra(f * (1 + 0.004 * lenta(d, r, 3))), 130, 1500, 1) * aspero(d, r, 36 + 4 * k, 0.8) * np.clip(t / 0.5, 0, 1) * np.exp(-t / 1.0)
        x += pan(s, k / 1.5 - 1) * 0.42
    return sala2(x, r, 2.4, 0.4, 1500)


@sonido(0.9)
def te_agarra(r):
    """Se te viene encima al revés y termina en tela."""
    d = 1.6
    u = 0.34
    x = np.zeros((S(d), 2))
    for p in (-0.8, 0.8):
        s = banda(rosa(u, r, 0.3), 250, 4200) * np.linspace(0, 1, S(u)) ** 3 * aspero(u, r, 57, 0.8)
        poner2(x, pan(s / np.abs(s).max(), p), 0.0, 0.8)
    t = T(1.2)
    b = np.sin(fase(np.interp(t, [0, 0.12, 1.2], [96, 50, 31]))) * np.exp(-t / 0.35)
    poner2(x, np.stack([b, b], 1), u, 1.5)
    for k, f in enumerate((185, 196, 277, 294)):
        s = banda(sierra(f * np.ones(S(1.2))), 180, 2600, 1) * aspero(1.2, r, 48 + 6 * k, 0.85) * np.exp(-t / 0.28)
        poner2(x, pan(s, k / 1.5 - 1), u, 0.55)
    c = _cobija(r)
    poner2(x, np.stack([c, c], 1), u + 0.05, 0.6)
    return np.tanh(sala2(x, r, 1.5, 0.3, 2400) * 1.1)


@sonido(0.6, 4.0)
def tension(r):
    """No se sabe si es música. Dos notas graves que se pelean y algo de metal frotado, lejos."""
    d = 36.0
    x = np.zeros((S(d), 2))
    for f, p, g in ((36.7, -0.3, 1.0), (38.4, 0.3, 0.9), (55.0, 0.0, 0.5), (73.9, -0.7, 0.28), (77.8, 0.7, 0.28)):
        x += pan(np.sin(fase(f * (1 + 0.004 * (lenta(d, r, 0.3) - 0.5)))) * lenta(d, r, 0.17, 0.3, 1.0), p) * g
    for t0, f, p in ((3.0, 311, -0.9), (11.0, 294, 0.9), (19.5, 330, 0.2), (27.0, 277, -0.5)):
        u = 7.0
        s = sum(np.sin(fase(f * h * (1 + 0.003 * (lenta(u, r, 1.1) - 0.5)))) / h ** 1.3 for h in (1.0, 2.76, 5.4))
        s = s * campana(u, 1.8) * (0.5 + 0.5 * aspero(u, r, 33, 0.9)) + 0.25 * banda(rosa(u, r), f * 0.9, f * 1.2) * campana(u, 2)
        poner2(x, pan(s, p), t0, 0.12)
    return sala2(x, r, 3.0, 0.5, 900)[:S(d)]


@sonido(0.85, 0.4)
def persecucion(r):
    """Muchos pies descalzos detrás, un pulso y respiraciones cortas."""
    comp = 60 / 148
    n = 16
    d = n * comp
    x = np.zeros((S(d + 0.4), 2))
    for k in range(n):
        u = 0.30
        b = np.sin(fase(np.interp(T(u), [0, 0.05, u], [118, 58, 40]))) * env(u, 0.002, 0.09)
        poner2(x, np.stack([b, b], 1), k * comp, 1.5 if k % 4 == 0 else 0.85)
        if k % 4 == 3:
            poner2(x, np.stack([b, b], 1), (k + 0.5) * comp, 0.7)
    for q in range(11):       # cada uno con su paso
        per, t0, p, g = r.uniform(0.29, 0.40), r.uniform(0, 0.4), r.uniform(-1, 1), r.uniform(0.15, 0.55)
        t = t0
        while t < d:
            poner2(x, pan(_descalzo(r), p), t, g); t += per * r.uniform(0.94, 1.06)
    t = T(d + 0.4)
    for f, p in ((61.7, -0.5), (65.4, 0.5), (92.5, 0.0)):
        x += pan(banda(sierra(f * np.ones(len(t))), 45, 700, 1) * aspero(d + 0.4, r, 37, 0.7), p)[:len(x)] * 0.42
    for k in range(8):
        s = formantes(rosa(0.42, r, 0.3), (650, 1500, 2800), (300, 450, 700)) * campana(0.42) * aspero(0.42, r, 52, 0.6)
        poner2(x, pan(s / np.abs(s).max(), (-0.7, 0.7)[k % 2]), k * 2 * comp + 0.1, 0.35)
    return np.tanh(x * 0.8)


# ------------------------------------------------------------ la cámara de video
@sonido(0.5)
def camara_sube(r):
    x = np.zeros(S(0.75))
    for t, g in ((0.0, 0.8), (0.07, 0.5), (0.17, 0.35)):
        poner(x, grano(0.03, 700, 4200, r, 0.006), t, g)
    u = 0.34
    m = banda(np.sign(np.sin(fase(np.interp(T(u), [0, 0.08, 0.28, u], [60, 210, 235, 90])))), 250, 2600) * campana(u, 0.6)
    poner(x, m / np.abs(m).max(), 0.16, 0.22)
    poner(x, np.sin(2 * np.pi * 2350 * T(0.07)) * campana(0.07, 0.3), 0.56, 0.20)
    return x


@sonido(0.45)
def camara_baja(r):
    x = np.zeros(S(0.5))
    poner(x, np.sin(2 * np.pi * 1760 * T(0.05)) * campana(0.05, 0.3), 0.0, 0.22)
    for t, g in ((0.10, 0.6), (0.19, 0.8), (0.25, 0.4)):
        poner(x, grano(0.03, 500, 3400, r, 0.007), t, g)
    return x


@sonido(0.4)
def visor_prende(r):
    """El condensador ruso: un silbido que sube hasta que casi no se oye."""
    d = 1.3
    t = T(d)
    f = 1500 + 8200 * (1 - np.exp(-t / 0.42))
    x = np.sin(fase(f)) * np.clip(t / 0.05, 0, 1) * np.exp(-t / 0.55) * 0.5
    poner(x, grano(0.03, 600, 5000, r, 0.005), 0, 1.0)
    poner(x, grano(0.02, 400, 2500, r, 0.004), 0.06, 0.7)
    return x


@sonido(0.30, 0.5)
def visor(r):
    d = 6.5
    t = T(d)
    return 0.20 * np.sin(2 * np.pi * 8900 * t) * lenta(d, r, 3, 0.6, 1) + 0.5 * bajo(np.sign(np.sin(2 * np.pi * 100 * t)), 600) * 0.4 + 0.25 * banda(rosa(d, r, 0.2), 2500, 9000)


@sonido(0.35, 0.5)
def cinta_video(r):
    d = 7.5
    t = T(d)
    x = banda(np.sign(np.sin(2 * np.pi * 29.97 * t)), 60, 900) * 0.18 + banda(rosa(d, r, 0.2), 1800, 9000) * 0.30 + banda(rosa(d, r), 150, 600) * 0.30 * lenta(d, r, 1.9, 0.6, 1)
    for k in np.arange(0.2, d - 0.1, 0.41):
        poner(x, grano(0.012, 900, 3800, r, 0.003), k, 0.35)
    return x


@sonido(0.35)
def zoom(r):
    u = 0.30
    m = banda(sierra(np.interp(T(u), [0, 0.05, 0.25, u], [90, 260, 270, 120])), 250, 3000) * campana(u, 0.4)
    return m


@sonido(0.45, 0.3)
def cinta_rapida(r):
    """La cinta adelantando."""
    d = 4.3
    t = T(d)
    x = banda(sierra(410 * (1 + 0.02 * np.sin(2 * np.pi * 5.1 * t))), 350, 5000) * 0.16 + banda(rosa(d, r, 0.1), 1500, 9000) * (0.4 + 0.6 * (np.sin(2 * np.pi * 17 * t) > 0)) * 0.5
    return x


@sonido(0.6)
def tecla_cinta(r):
    x = np.zeros(S(0.45))
    poner(x, grano(0.05, 250, 2600, r, 0.012), 0, 1.0)
    poner(x, bajo(blanco(0.06, r), 260) * env(0.06, 0.002, 0.014), 0.0, 2.2)
    poner(x, grano(0.03, 600, 3800, r, 0.006), 0.13, 0.7)
    return x


@sonido(0.5)
def cierre_carpa(r):
    """El cierre de una carpa, despacio, desde afuera."""
    d = 2.8
    t = T(d)
    v_ = np.interp(t, [0, 0.3, 1.1, 1.5, 1.7, 2.5, d], [0, 1, 0.7, 0.0, 0.5, 1.0, 0])
    x = np.zeros(S(d)); q = 0.0
    while q < d - 0.05:
        k = v_[int(q * FS)]
        if k > 0.05:
            poner(x, grano(0.010, 1200, 6500, r, 0.002), q, 0.5 + 0.5 * k)
            q += 0.012 / (0.25 + k)
        else:
            q += 0.02
    return sala(x + 0.10 * banda(rosa(d, r), 300, 2000) * v_, r, 0.6, 0.15, 3000)


MIEDO = [n for n, (f, _, _) in TODOS.items() if getattr(f, "__module__", "") == __name__]
