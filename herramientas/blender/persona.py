"""Cuerpo base paramétrico: un esqueleto (posición de cada articulación) y ropa, manos
y cabeza hechas con SDF encima. Cada postura es un diccionario de direcciones; no hay
huesos deformando una malla, cada pose se modela de nuevo y por eso no se rompe."""
import numpy as np
from sdf import Campo, v, unit, ruido3
from comun import *
from hornear import hornear, de_campo

# largo de cada tramo para una persona de 1,70 m
MED = dict(torso=0.50, cuello=0.10, cabeza=0.105, hombro=0.175, brazo=0.275, antebrazo=0.245,
           cadera=0.095, muslo=0.415, pierna=0.405, pie=0.17)

PIEL = {"clara": "#c99a78", "tostada": "#a87650", "morena": "#7a5138", "palida": "#d0a88c"}


def rot(eje, ang):
    e = unit(eje)
    K = np.array([[0, -e[2], e[1]], [e[2], 0, -e[0]], [-e[1], e[0], 0]])
    return np.eye(3) + np.sin(ang) * K + (1 - np.cos(ang)) * K @ K


def base(u, f):
    """Marco (derecha, adelante, arriba) en columnas, con u exacto."""
    u = unit(u)
    f = unit(np.asarray(f, float) - (np.asarray(f, float) @ u) * u)
    return np.stack([np.cross(f, u), f, u], 1)


# ---------------------------------------------------------------- esqueleto
def esqueleto(pose, alto=1.70):
    """pose: pelvis, tronco(u), frente(f), [tronco2], [frente_pelvis], cabeza(u,f),
    brazo_i/d: (dir brazo, dir antebrazo), pierna_i/d: (dir muslo, dir pierna, dir pie)."""
    s = alto / 1.70
    J = {}
    P = np.asarray(pose["pelvis"], float)
    u1 = unit(pose["tronco"])
    u2 = unit(pose.get("tronco2", u1))
    fp = pose.get("frente_pelvis", pose["frente"])
    Bp, Bc = base(u1, fp), base(u2, pose["frente"])
    medio = P + u1 * MED["torso"] * 0.42 * s
    C = medio + u2 * MED["torso"] * 0.58 * s          # base del cuello
    J.update(pelvis=P, medio=medio, cuello=C, Bp=Bp, Bc=Bc)
    der = Bc[:, 0]
    for lado, sg in (("i", -1), ("d", 1)):
        ade = pose.get("hombro_" + lado, (0, 0, 0))     # corrimiento local (lado, frente, arriba)
        H = C - u2 * 0.045 * s + sg * der * MED["hombro"] * s + Bc @ np.asarray(ade, float)
        db, da = pose["brazo_" + lado][:2]
        E = H + unit(db) * MED["brazo"] * s
        W = E + unit(da) * MED["antebrazo"] * s
        J["hombro_" + lado], J["codo_" + lado], J["muneca_" + lado] = H, E, W
        K0 = P + sg * Bp[:, 0] * MED["cadera"] * s - u1 * 0.02 * s
        dm, dp, dpie = pose["pierna_" + lado]
        R = K0 + unit(dm) * MED["muslo"] * s
        T = R + unit(dp) * MED["pierna"] * s
        J["cadera_" + lado], J["rodilla_" + lado], J["tobillo_" + lado] = K0, R, T
        J["punta_" + lado] = T + unit(dpie) * MED["pie"] * s
    uh, fh = pose.get("cabeza", (u2, pose["frente"]))
    Bh = base(uh, fh)
    J["Bh"] = Bh
    J["craneo"] = C + (unit(uh) * 0.55 + u2 * 0.45) * (MED["cuello"] + MED["cabeza"] * 0.62) * s \
        + Bc @ np.asarray(pose.get("cabeza_mueve", (0, 0, 0)), float)
    J["s"] = s
    return J


# ---------------------------------------------------------------- manos
DEDOS = {  # corrimiento lateral hacia el pulgar, avance de la base, largos, radios
    "indice": (0.0290, 0.090, (0.043, 0.026, 0.021), (0.0092, 0.0084, 0.0076, 0.0066)),
    "medio": (0.0095, 0.094, (0.047, 0.030, 0.022), (0.0094, 0.0086, 0.0078, 0.0068)),
    "anular": (-0.0100, 0.091, (0.044, 0.028, 0.022), (0.0090, 0.0082, 0.0074, 0.0064)),
    "menique": (-0.0285, 0.083, (0.035, 0.021, 0.019), (0.0080, 0.0072, 0.0065, 0.0056)),
}

MANO_SUELTA = dict(indice=(18, 25, 12, 4), medio=(22, 30, 14, 0), anular=(26, 32, 14, -3),
                   menique=(28, 30, 14, -8), pulgar=(35, 20, 15))
MANO_PLANA = dict(indice=(4, 6, 4, 6), medio=(3, 5, 4, 0), anular=(4, 6, 4, -5),
                  menique=(6, 8, 4, -12), pulgar=(48, 8, 8))
MANO_PUNO = dict(indice=(70, 85, 45, 1), medio=(74, 88, 45, 0), anular=(76, 88, 45, -1),
                 menique=(78, 86, 45, -3), pulgar=(8, 40, 35))


def mano(c, W, D, N, lado, dedos=MANO_SUELTA, s=1.0, color=(1, 1, 1), grueso=1.0,
         menique_largo=1.0, unas=False, solo=None, sin=()):
    """Agrega una mano al campo c. D: hacia los dedos, N: hacia donde mira la palma.
    dedos: por dedo (flexión base, media, punta, separación) en grados. Devuelve puntas."""
    W, D = np.asarray(W, float), unit(D)
    N = unit(np.asarray(N, float) - (np.asarray(N, float) @ D) * D)
    T = np.cross(N, D) if lado == "i" else np.cross(D, N)      # hacia el pulgar
    puntas = {}
    kd = 0.006 * s
    if solo is None:
        B = np.stack([T, D, N], 1)
        c.capsula(W - D * 0.03 * s, W + D * 0.012 * s, 0.027 * s * grueso, 0.027 * s * grueso, color,
                  k=0.012 * s, aplasta=(N, 0.72))
        c.caja(W + (D * 0.050 + T * 0.001) * s, np.array([0.036 * grueso, 0.044, 0.0125 * grueso]) * s,
               0.0115 * s, B, color, k=0.018 * s)
        c.elipsoide(W + (D * 0.040 + T * 0.024 + N * 0.008) * s, np.array([0.016, 0.030, 0.013]) * s * grueso,
                    B, color, k=0.014 * s)
        c.elipsoide(W + (D * 0.036 - T * 0.024 + N * 0.006) * s, np.array([0.013, 0.032, 0.012]) * s * grueso,
                    B, color, k=0.014 * s)
    for nombre, (lat, av, largos, radios) in DEDOS.items():
        if (solo and nombre != solo) or nombre in sin:
            continue
        f1, f2, f3, sep = dedos[nombre]
        p = W + (D * av + T * lat) * s
        d = rot(N, np.radians(sep) * (-1 if lado == "i" else 1)) @ D
        if d @ T * sep < 0:                                    # separación positiva = hacia el pulgar
            d = rot(N, -np.radians(sep) * (-1 if lado == "i" else 1)) @ D
        n = N.copy()
        esc = menique_largo if nombre == "menique" else 1.0
        rad = [r * s * grueso for r in radios]
        raiz = p - d * 0.030 * s
        if solo is None or nombre != solo:
            c.capsula(raiz, p, rad[0] * 1.05, rad[0], color, k=0.010 * s)
        eje = np.cross(d, n)
        for i, (fl, L) in enumerate(zip((f1, f2, f3), largos)):
            R = rot(eje, np.radians(fl))
            d, n = R @ d, R @ n
            q = p + d * L * s * esc
            c.capsula(p, q, rad[i], rad[i + 1], color, k=kd if i else 0.008 * s)
            if i < 2:
                c.elipsoide(q - n * 0.0012 * s, np.array([1.06, 1.06, 1.06]) * rad[i + 1], color=color, k=kd)
            p = q
        if unas:
            Bn = np.stack([np.cross(d, -n), d, -n], 1)
            c.elipsoide(p - n * rad[3] * 0.62 + d * 0.001 * s, np.array([0.0052, 0.0072, 0.0028]) * s * grueso,
                        Bn, srgb("#c9a08a"), k=0.0012)
        puntas[nombre] = p
    if solo is None:
        ab, f1, f2 = dedos["pulgar"]
        p = W + (D * 0.022 + T * 0.022 + N * 0.006) * s
        a = np.radians(ab)
        d = unit(D * np.cos(a) + T * np.sin(a) * 0.9 + N * 0.35)
        q = p + d * 0.044 * s
        c.capsula(p, q, 0.0145 * s * grueso, 0.0115 * s * grueso, color, k=0.014 * s)
        eje = unit(np.cross(d, N * 0.55 - T * 0.85))
        for fl, L, r0, r1 in ((f1, 0.033, 0.0112, 0.0102), (f2, 0.026, 0.0102, 0.0082)):
            d = rot(eje, np.radians(fl)) @ d
            p, q = q, q + d * L * s
            c.capsula(p, q, r0 * s * grueso, r1 * s * grueso, color, k=kd)
        if unas:
            n = unit(np.cross(eje, d))
            Bn = np.stack([np.cross(d, -n), d, -n], 1)
            c.elipsoide(q - n * 0.0056 * s, np.array([0.0066, 0.0085, 0.003]) * s, Bn, srgb("#c9a08a"), k=0.0012)
        puntas["pulgar"] = q
    return puntas


# ---------------------------------------------------------------- ropa
def pliegues(J, fuerza=1.0, semilla=1, largo=0.05):
    """Arrugas: ruido suave más anillos cerca de codos, rodillas e ingles."""
    puntos = []
    for l in "id":
        puntos += [(J["codo_" + l], J["muneca_" + l] - J["hombro_" + l], 0.10, 0.0036),
                   (J["rodilla_" + l], J["tobillo_" + l] - J["cadera_" + l], 0.13, 0.0045),
                   (J["muneca_" + l], J["muneca_" + l] - J["codo_" + l], 0.08, 0.0034),
                   (J["tobillo_" + l], J["tobillo_" + l] - J["rodilla_" + l], 0.10, 0.0040),
                   (J["cadera_" + l], J["rodilla_" + l] - J["pelvis"], 0.12, 0.0040)]
    puntos.append((J["medio"], J["cuello"] - J["pelvis"], 0.16, 0.0036))

    def fn(p):
        d = 0.0035 * ruido3(p, 0.11, semilla) + 0.0016 * ruido3(p, 0.035, semilla + 5)
        torce = 0.012 * ruido3(p, 0.09, semilla + 9, 1)
        for c, eje, radio, amp in puntos:
            q = p - c
            t = q @ unit(eje) + torce
            w = np.exp(-(q * q).sum(-1) / radio ** 2)
            d = d + amp * w * np.sin(t * 2 * np.pi / largo)
        return d * fuerza
    return fn


def ropa_arriba(J, ancho=1.0, panza=0.0, holgura=0.010, color=(1, 1, 1), color2=None, manga=1.0,
                cuello="alto", semilla=1, faldon=0.05, paso=0.0075, pecho=0.0):
    s = J["s"]
    c = Campo(paso, k=0.045)
    color, color2 = srgb(color), srgb(color2 or color)
    P, M, C, Bp, Bc = J["pelvis"], J["medio"], J["cuello"], J["Bp"], J["Bc"]
    h = holgura
    c.elipsoide(C - Bc[:, 2] * 0.135 * s, np.array([0.150 * ancho, 0.108 * ancho, 0.150]) * s + h, Bc, color)
    c.elipsoide(M + Bp[:, 1] * (0.012 + panza * 0.5) * s, np.array([0.140 * ancho, 0.108 * ancho + panza, 0.140]) * s + h, Bp, color)
    c.elipsoide(P + Bp[:, 2] * 0.03 * s, np.array([0.158 * ancho, 0.118 * ancho, 0.095]) * s + h, Bp, color)
    # la tela cuelga recta del pecho a la cadera: sin esto se marca una cintura de avispa
    c.capsula(C - Bc[:, 2] * 0.17 * s, P - Bp[:, 2] * max(0.02, faldon - 0.03) * s, 0.146 * s * ancho + h, 0.150 * s * ancho + h if faldon < 0.07 else max(0.158 * ancho, 0.182) * s + h + 0.006, color, k=0.04,
              aplasta=(unit(Bc[:, 1] + Bp[:, 1]), min(1.0, 0.72 + 2.6 * panza)))
    if pecho:
        for sg in (-1, 1):
            c.elipsoide(C + (-Bc[:, 2] * 0.18 + Bc[:, 1] * 0.085 * ancho + sg * Bc[:, 0] * 0.062) * s,
                        np.array([0.058, 0.045, 0.058]) * s * (1 + pecho), Bc, color, k=0.05)
    for l, sg in (("i", -1), ("d", 1)):
        H, E, W = J["hombro_" + l], J["codo_" + l], J["muneca_" + l]
        # trapecio en pendiente y hombro redondo: el hombro cae por debajo del cuello
        c.capsula(C + (Bc[:, 2] * 0.018 + sg * Bc[:, 0] * 0.035) * s, H - (Bc[:, 2] * 0.020 + sg * Bc[:, 0] * 0.010) * s, 0.040 * s + h * 0.4, 0.044 * s * (0.6 + 0.4 * ancho) + h, color, k=0.05)
        fin = E + (W - E) * min(manga, 0.97)
        g = (0.8 + 0.2 * ancho)
        c.capsula(H + unit(E - H) * 0.034 * s, E, 0.050 * s * g + h, 0.044 * s * g + h, color)
        c.capsula(E, fin, 0.043 * s * g + h, 0.032 * s * g + h, color)
        d = unit(W - E)
        c.toro(fin - d * 0.012, d, 0.029 * s * g + h * 0.6, 0.009, color2, k=0.008)
        c.capsula(fin + d * 0.012, fin + d * 0.05, 0.026 * s * g + h * 0.2, 0.026 * s * g, None, k=0.004, modo="resta")
    if cuello == "alto":
        c.capsula(C - Bc[:, 2] * 0.02 * s, C + (Bc[:, 2] * 0.045 + Bc[:, 1] * 0.012) * s, 0.066 * s, 0.060 * s, color2, k=0.02)
        c.capsula(C + (Bc[:, 2] * 0.045 + Bc[:, 1] * 0.012) * s, C + (Bc[:, 2] * 0.12 + Bc[:, 1] * 0.012) * s, 0.052 * s, 0.056 * s, None, k=0.008, modo="resta")
    elif cuello == "pijama":
        for sg in (-1, 1):
            c.capsula(C + (sg * Bc[:, 0] * 0.055 - Bc[:, 1] * 0.02 + Bc[:, 2] * 0.022) * s,
                      C + (sg * Bc[:, 0] * 0.045 + Bc[:, 1] * 0.086 * ancho - Bc[:, 2] * 0.075) * s, 0.015, 0.018, color2, k=0.006)
    c.semiespacio(P - Bp[:, 2] * faldon * s, -Bp[:, 2], k=0.012)
    c.toro(P - Bp[:, 2] * (faldon - 0.012) * s, Bp[:, 2], 0.0001, 0.0001, color2, k=0.001)
    c.deformar(pliegues(J, 1.0, semilla))
    return c


def ropa_abajo(J, ancho=1.0, holgura=0.010, color=(1, 1, 1), color2=None, semilla=2, paso=0.0075, corte=0.0):
    s = J["s"]
    c = Campo(paso, k=0.035)
    color, color2 = srgb(color), srgb(color2 or color)
    P, Bp, h = J["pelvis"], J["Bp"], holgura
    g = 0.75 + 0.25 * ancho
    c.elipsoide(P, np.array([0.150 * ancho, 0.112 * ancho, 0.115]) * s + h * 0.5, Bp, color)
    for l in "id":
        K0, R, T = J["cadera_" + l], J["rodilla_" + l], J["tobillo_" + l]
        c.capsula(K0, R, 0.083 * s * g + h, 0.057 * s * g + h, color)
        d = unit(T - R)
        fin = T - d * (0.01 + corte)
        c.capsula(R, fin, 0.055 * s * g + h, 0.043 * s * g + h * 1.4, color)
        c.toro(fin - d * 0.008, d, 0.038 * s * g + h * 1.2, 0.009, color2, k=0.008)
        c.capsula(fin + d * 0.018, fin + d * 0.08, 0.040 * s * g + h, 0.040 * s * g + h, None, k=0.004, modo="resta")
    c.deformar(pliegues(J, 1.15, semilla, 0.058))
    return c


def botonera(J, color, faldon=0.09, cuello="#ffffff", boton="#c9bda2", bolsillo=True):
    """Pinta la camisa: tapeta, botones, solapas, bolsillo y dobladillo. Todo sobre la textura."""
    s, C, P, Bc, Bp = J["s"], J["cuello"], J["pelvis"], J["Bc"], J["Bp"]
    orilla, claro, bot = srgb(color) * 0.50, srgb(color) * srgb(cuello) * 1.12, srgb(boton) * 0.8
    def pinta(p, n, c):
        q = (p - C) @ Bc / s
        frente = (n @ Bc[:, 1] > 0.15) & (q[:, 1] > 0)
        x, z = q[:, 0], q[:, 2]
        bajo = -((p - P) @ Bp[:, 2]) / s
        cuerpo = np.abs(x) < 0.17
        solapa = frente & (z > -0.135) & (z < 0.05) & (np.abs(x) < 0.028 + 0.50 * (z + 0.135)) & (np.abs(x) > 0.42 * (z + 0.135))
        c = np.where(solapa[:, None], claro, c)
        filo = frente & (z > -0.145) & (z < 0.03) & (np.abs(np.abs(x) - (0.030 + 0.50 * (z + 0.137))) < 0.0045)
        tapeta = frente & (z < -0.125) & (np.abs(np.abs(x - 0.004) - 0.019) < 0.0035)
        dob = cuerpo & (np.abs(bajo - (faldon - 0.026)) < 0.004)
        bol = np.zeros(len(p), bool)
        if bolsillo:
            u, w = np.abs(x + 0.082) - 0.040, np.abs(z + 0.195) - 0.045
            bol = frente & (np.maximum(u, w) < 0.0) & (np.maximum(u, w) > -0.006)
        c = np.where((filo | tapeta | dob | bol)[:, None], orilla, c)
        dz = np.abs((-z - 0.165) % 0.078 - 0.039)
        b = frente & (z < -0.13) & (bajo < faldon - 0.03) & (np.hypot(x - 0.004, dz) < 0.0115)
        return np.where(b[:, None], bot, c)
    return pinta


def costuras(J, color, vaquero=True):
    """Pantalón: costura de los lados, bolsillos y rodillas gastadas."""
    s = J["s"]
    hilo, gastado = srgb("#a8804a") * 0.55, srgb(color) * 1.5
    def pinta(p, n, c):
        q = (p - J["pelvis"]) @ J["Bp"] / s
        for l, sg in (("i", -1), ("d", 1)):
            for a, b in (("cadera_", "rodilla_"), ("rodilla_", "tobillo_")):
                A, B = J[a + l], J[b + l]
                e = unit(B - A); r = p - A; t = r @ e
                d = r - t[:, None] * e
                lado = unit(J["Bp"][:, 0] * sg - (J["Bp"][:, 0] * sg @ e) * e)
                ang = np.arctan2(d @ np.cross(e, lado), d @ lado)
                en = (t > -0.02) & (t < np.linalg.norm(B - A)) & (np.linalg.norm(d, axis=1) < 0.13)
                c = np.where((en & (np.abs(ang) < 0.055))[:, None], c * 0.55, c)
            if vaquero:
                g = np.exp(-((p - J["rodilla_" + l]) ** 2).sum(1) / (0.075 * s) ** 2)[:, None]
                c = c * (1 - 0.45 * g) + gastado * 0.45 * g
                u = np.abs(q[:, 0] - sg * 0.085); w = q[:, 2] - 0.045
                bol = (n @ J["Bp"][:, 1] > 0.2) & (np.abs(w - (u - 0.03) * 0.9) < 0.005) & (u < 0.05)
                tras = (n @ J["Bp"][:, 1] < -0.2) & (np.abs(np.maximum(np.abs(q[:, 0] - sg * 0.075) - 0.045, np.abs(q[:, 2] - 0.01) - 0.05)) < 0.004)
                c = np.where((bol | tras)[:, None], hilo, c)
        if vaquero:
            br = (n @ J["Bp"][:, 1] > 0.3) & (np.abs(q[:, 0] - 0.012) < 0.004) & (q[:, 2] > -0.05)
            c = np.where(br[:, None], c * 0.5, c)
        return c
    return pinta


def pies(J, tipo="botas", color="#4a3423", piel="#c99a78", paso=0.006):
    """botas, medias o descalzo."""
    s = J["s"]
    c = Campo(paso, k=0.02)
    col = srgb(color)
    for l in "id":
        R, T, Q = J["rodilla_" + l], J["tobillo_" + l], J["punta_" + l]
        dp, d = unit(R - T), unit(Q - T)
        ab = unit(-dp + d * (dp @ d))        # hacia la suela
        lat = np.cross(d, ab)
        B = np.stack([lat, d, ab], 1)
        if tipo == "botas":
            c.capsula(T + dp * 0.13 * s, T, 0.050 * s, 0.047 * s, col, k=0.02)
            c.elipsoide(T + (d * 0.075 + ab * 0.045) * s, np.array([0.045, 0.125, 0.042]) * s, B, col, k=0.03)
            c.elipsoide(T + (d * 0.150 + ab * 0.050) * s, np.array([0.046, 0.052, 0.034]) * s, B, col, k=0.02)
            c.caja(T + (d * 0.070 + ab * 0.084) * s, np.array([0.046, 0.135, 0.011]) * s, 0.010, B, srgb("#2a211b"), k=0.004)
            for i in range(4):
                q = T + (dp * (0.09 - i * 0.03) + d * (0.044 + i * 0.012)) * s
                c.capsula(q - lat * 0.026 * s, q + lat * 0.026 * s, 0.005, color=srgb("#8a6a3a"), k=0.003)
            c.toro(T + dp * 0.145 * s, dp, 0.042 * s, 0.010, srgb("#8c7f66"), k=0.006)
        else:
            cc = col if tipo == "medias" else srgb(piel)
            c.capsula(T + dp * 0.09 * s, T, 0.036 * s, 0.036 * s, cc, k=0.02)
            c.elipsoide(T + (d * 0.03 + ab * 0.035) * s, np.array([0.034, 0.075, 0.034]) * s, B, cc, k=0.03)
            c.elipsoide(T + (d * 0.115 + ab * 0.050) * s, np.array([0.043, 0.062, 0.021]) * s, B, cc, k=0.03)
            if tipo == "descalzo":
                sg = 1 if l == "i" else -1
                for i in range(5):
                    x = (0.030 - i * 0.0145) * sg
                    c.elipsoide(T + (d * (0.176 - i * i * 0.0022 - i * 0.003) + ab * 0.054 + lat * x) * s,
                                np.array([0.0125 if i == 0 else 0.0082, 0.017, 0.010]) * s, B, cc, k=0.004)
    return c


# ---------------------------------------------------------------- silueta
def silueta(objs, paso=0.003):
    """Máscara vista desde arriba de una lista de (objeto, dilatación en metros)."""
    from scipy.ndimage import distance_transform_edt
    from PIL import Image, ImageDraw
    todo = np.concatenate([leer(o)[0] for o, _ in objs])
    lo, hi = todo[:, :2].min(0) - 0.12, todo[:, :2].max(0) + 0.12
    n = np.ceil((hi - lo) / paso).astype(int)
    fuera = np.full((n[1], n[0]), 9.0)
    for o, dil in objs:
        im = Image.new("1", (int(n[0]), int(n[1])))
        dr = ImageDraw.Draw(im)
        p = (leer(o)[0][:, :2] - lo) / paso
        for f in o.data.polygons:
            dr.polygon([tuple(p[i]) for i in f.vertices], fill=1, outline=1)
        d = distance_transform_edt(~np.array(im)) * paso - dil
        fuera = np.minimum(fuera, d)
    return fuera, lo, paso
