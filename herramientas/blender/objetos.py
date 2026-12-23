"""Objetos: puesto de Lyle, balanza, lámpara, cartón, camioneta, campamento.
Uso: objetos.py <nombre> (sin argumentos: todos)."""
import sys, os
sys.path.insert(0, os.path.dirname(__file__))
from taller import *
from sdf import Campo

MADERA, MADERA2, HIERRO, ACERO = "#94754c", "#7a5d3a", "#33322f", "#8b8d8a"
Y90 = rot((0, 1, 0), np.pi / 2)
X90 = rot((1, 0, 0), np.pi / 2)


def puesto():
    p = Pieza()
    for i in range(4):
        p.caja((0, -0.27 + i * 0.18, 0.80 + (0.002 if i % 2 else 0)), (0.86, 0.086, 0.016), [MADERA, "#a08055", MADERA2, "#8c6d45"][i], bisel=0.004)
    for x in (-0.62, 0.62):
        p.caja((x, 0, 0.755), (0.045, 0.34, 0.03), MADERA2, bisel=0.004)
        for y in (-1, 1):
            for s in (-1, 1):
                p.cilindro((x + s * 0.03, y * 0.24, 0.75), (x + s * 0.20, y * 0.30, 0.0), 0.022, MADERA2, lados=6)
        p.caja((x, 0, 0.30), (0.012, 0.27, 0.03), MADERA2)
    p.objeto("mesa", "madera", 0.9, sombra=0.10)
    c = Pieza()          # cajones de fruta apilados
    for (x, y, z, g) in ((-1.25, 0.05, 0.16, 0.1), (-1.27, 0.03, 0.49, -0.12), (1.22, -0.05, 0.16, -0.15)):
        R = rot((0, 0, 1), g)
        for s in (-1, 1):
            c.caja(v(x, y, z) + R @ v(0.27 * s, 0, 0), (0.012, 0.19, 0.15), MADERA2, R)
            for k in range(3):
                c.caja(v(x, y, z) + R @ v(0, 0.195 * s, -0.10 + k * 0.10), (0.28, 0.006, 0.040), [MADERA, "#a88a5c", "#9a7a4e"][k], R)
        c.caja((x, y, z - 0.145), (0.27, 0.19, 0.008), MADERA2, R)
    c.objeto("cajones", "madera", 0.9, sombra=0.10)
    exportar("puesto")
    vista_previa("puesto", ((25, 20),), muestras=8)


def balanza():
    """De aguja, con plato. La cara mira a +y (hacia quien compra: -z en Godot)."""
    p = Pieza()
    p.caja((0, 0, 0.018), (0.115, 0.095, 0.018), "#5d6a5c", bisel=0.008)
    p.torno([(0.105, 0), (0.092, 0.05), (0.088, 0.12), (0.095, 0.21), (0.08, 0.225), (0.0001, 0.226)], "#5d6a5c", 28, (0, 0, 0.03))
    p.torno([(0.0001, 0), (0.098, 0.0), (0.104, 0.006), (0.104, 0.028), (0.0001, 0.030)], "#4a5549", 36, (0, 0.066, 0.150), (0, 1, 0))
    p.torno([(0.0001, 0.0), (0.094, 0.0)], "#c9b78c", 36, (0, 0.0975, 0.150), (0, 1, 0))
    p.toro((0, 0.098, 0.150), (0, 1, 0), 0.0985, 0.0065, "#8d8a78", 40, 8)
    for i in range(41):      # marcas: 0 a 2 kg en 300 grados
        a = np.radians(-150 + 300 * i / 40)
        l, g = (0.018, 0.0016) if i % 5 == 0 else (0.009, 0.0008)
        d = v(-np.sin(a), 0, np.cos(a))      # visto desde +y, crece en sentido horario
        t = v(d[2], 0, -d[0])
        q = [v(0, 0.0982, 0.150) + d * r + t * s for r, s in ((0.086 - l, -g), (0.086, -g), (0.086, g), (0.086 - l, g))]
        p._suma(q, [(0, 1, 2, 3)], "#2a2622")
        p._suma(q, [(3, 2, 1, 0)], "#2a2622")
    p.objeto("cuerpo", "esmalte", 0.45, suave=True, sombra=0.05)
    a = Pieza()
    o = v(0, 0.1005, 0.150)
    a.caja(o + v(0, 0, 0.030), (0.0022, 0.0008, 0.045), "#8f2a1c")
    a.torno([(0.0001, 0.003), (0.008, 0.002), (0.009, 0)][::-1], "#2a2622", 14, o, (0, 1, 0))
    a.objeto("aguja", "esmalte", 0.5, origen=o)
    b = Pieza()
    b.torno([(0.012, 0.0), (0.012, 0.035)], ACERO, 10)
    b.torno([(0.0001, 0.036), (0.10, 0.036), (0.135, 0.050), (0.140, 0.056), (0.137, 0.058), (0.10, 0.042), (0.0001, 0.041)], "#8f918c", 36)
    b.objeto("plato", "metal", 0.35, suave=True, origen=(0, 0, 0))
    bpy.data.objects["plato"].location = Vector((0, 0, 0.255))
    exportar("balanza")
    vista_previa("balanza", ((0, 8), (35, 25)), muestras=10)


def lampara_gas():
    p = Pieza()
    p.torno([(0.0001, 0), (0.080, 0), (0.086, 0.012), (0.086, 0.060), (0.074, 0.085), (0.030, 0.098), (0.030, 0.115), (0.058, 0.118), (0.058, 0.128)], "#7c2f22", 26)
    p.torno([(0.060, 0.262), (0.088, 0.268), (0.082, 0.282), (0.045, 0.300), (0.030, 0.325), (0.0001, 0.330)], "#3f4a3a", 26)
    for i in range(4):
        a = i * np.pi / 2 + 0.4
        p.cilindro((0.060 * np.cos(a), 0.060 * np.sin(a), 0.122), (0.060 * np.cos(a), 0.060 * np.sin(a), 0.268), 0.0022, ACERO, lados=6, tapas=False)
    p.cilindro((0.078, 0, 0.05), (0.110, 0, 0.055), 0.011, ACERO, lados=10)
    p.tubo([v(np.cos(t) * 0.088, 0, 0.268 + np.sin(t) * 0.17) for t in np.linspace(0, np.pi, 14)], 0.0024, ACERO, 6)
    p.objeto("lampara", "esmalte", 0.45, suave=True)
    c = Campo(0.004, 0.01)
    c.elipsoide(v(0, 0, 0.185), v(0.017, 0.017, 0.030), color=srgb("#ffd28a"))
    desde_campo("camisa", c, material("luz_gas", "#ffd28a", 1.0, vertice=True), 300, oclusion=0)
    g = Pieza()
    g.torno([(0.050, 0.128), (0.056, 0.16), (0.056, 0.23), (0.050, 0.262)], "#b9a884", 26)
    g.objeto("vidrio", "vidrio", 0.1, suave=True)
    exportar("lampara_gas")
    vista_previa("lampara_gas", ((30, 10),), muestras=8)


def carton():
    p = Pieza()
    rng = np.random.default_rng(1)
    def f(a, b):
        return v((a - 0.5) * 0.62, 0.012 * np.sin(a * 3.0) + 0.006 * np.sin(b * 4 + 1), (b - 0.5) * 0.42)
    p.tela(f, 12, 8, "#b08c5c")
    ob = p.objeto("carton", "carton", 0.95)
    aplicar(ob, "SOLIDIFY", thickness=0.007, offset=0)
    exportar("carton")


def camioneta():
    """Pickup de los ochenta, limpia. Frente hacia +y, volante a la izquierda (-x)."""
    VERDE, CREMA, NEGRO, CROMO = "#5f7a6a", "#c2b48e", "#24231f", "#a3a39a"
    p = Pieza()
    # chasis y caja
    p.caja((0, 0, 0.46), (0.42, 2.35, 0.07), NEGRO)
    p.caja((0, -1.38, 0.70), (0.86, 1.02, 0.03), "#4c5f53", bisel=0.01)
    for s in (-1, 1):
        p.caja((s * 0.89, -1.38, 0.90), (0.055, 1.05, 0.25), VERDE, bisel=0.03)
        p.caja((s * 0.915, -1.38, 0.84), (0.035, 1.05, 0.055), CREMA, bisel=0.01)
        p.caja((s * 0.89, 1.52, 0.86), (0.055, 0.72, 0.26), VERDE, bisel=0.04)
        p.caja((s * 0.915, 1.42, 0.84), (0.035, 0.62, 0.055), CREMA, bisel=0.01)
        # puerta: solo la parte de abajo, la ventana va abierta
        p.caja((s * 0.90, 0.24, 0.84), (0.045, 0.56, 0.30), VERDE, bisel=0.02)
        p.caja((s * 0.93, 0.24, 0.84), (0.022, 0.56, 0.055), CREMA, bisel=0.01)
        p.caja((s * 0.955, 0.02, 1.00), (0.012, 0.06, 0.012), CROMO, bisel=0.004)
        # parantes
        p.cilindro((s * 0.86, 0.82, 1.12), (s * 0.72, 0.36, 1.68), 0.032, VERDE, lados=8)
        p.cilindro((s * 0.86, -0.30, 1.12), (s * 0.74, -0.24, 1.68), 0.050, VERDE, lados=8)
        # espejo
        p.cilindro((s * 0.90, 0.72, 1.16), (s * 1.08, 0.74, 1.24), 0.010, CROMO, lados=6)
        p.caja((s * 1.10, 0.74, 1.27), (0.055, 0.016, 0.085), CROMO, bisel=0.01)
        # guardabarros
        for y in (1.40, -1.42):
            p.torno([(0.44, -0.06), (0.46, 0.0), (0.44, 0.045), (0.40, 0.05)], VERDE, 28, (s * 0.90, y, 0.40), (s, 0, 0))
    p.caja((0, -2.42, 0.90), (0.86, 0.035, 0.25), VERDE, bisel=0.02)
    p.caja((0, -0.36, 0.95), (0.86, 0.035, 0.42), VERDE, bisel=0.02)
    p.caja((0, -0.30, 1.40), (0.72, 0.02, 0.07), VERDE, bisel=0.01)
    # techo y capó
    p.caja((0, 0.05, 1.705), (0.76, 0.42, 0.045), VERDE, bisel=0.04)
    p.caja((0, 1.46, 1.09), (0.84, 0.74, 0.055), VERDE, bisel=0.045)
    p.caja((0, 1.46, 1.14), (0.36, 0.66, 0.018), VERDE, bisel=0.015)
    p.caja((0, 0.78, 1.10), (0.84, 0.07, 0.05), VERDE, bisel=0.02)
    # frente
    p.caja((0, 2.21, 0.90), (0.84, 0.035, 0.17), "#3a3a36", bisel=0.01)
    for i in range(5):
        p.caja((0, 2.255, 0.80 + i * 0.05), (0.50, 0.008, 0.008), CROMO)
    p.caja((0, 2.33, 0.60), (0.94, 0.055, 0.075), CROMO, bisel=0.02)
    p.caja((0, -2.52, 0.56), (0.92, 0.05, 0.07), CROMO, bisel=0.02)
    p.caja((0, 2.392, 0.60), (0.15, 0.004, 0.05), "#b8a878")
    # cabina por dentro
    p.caja((0, 0.10, 0.62), (0.84, 0.70, 0.02), NEGRO)
    p.caja((0, -0.06, 0.80), (0.74, 0.24, 0.10), "#7a5236", bisel=0.05)
    p.caja((0, -0.24, 1.10), (0.74, 0.07, 0.27), "#7a5236", rot((1, 0, 0), 0.14), bisel=0.05)
    p.caja((0, 0.74, 1.02), (0.80, 0.09, 0.10), "#3b3a34", bisel=0.03)
    p.caja((0.12, 0.655, 1.03), (0.11, 0.012, 0.035), "#57503f", bisel=0.004)      # radio
    p.objeto("carroceria", "pintura_auto", 0.35, suave=True, sombra=0.05)
    f = Pieza()
    for s in (-1, 1):
        f.torno([(0.0001, 0.02), (0.085, 0.012), (0.095, 0.0)][::-1], "#d8c48c", 20, (s * 0.64, 2.245, 0.92), (0, 1, 0))
    f.objeto("faros", "faro", 0.2, suave=True)
    r = Pieza()
    for y in (1.40, -1.42):
        for s in (-1, 1):
            r.torno([(0.0001, -0.02), (0.13, -0.02), (0.20, 0.0), (0.21, 0.05), (0.24, 0.07), (0.355, 0.055), (0.375, 0.02), (0.375, -0.10), (0.35, -0.13), (0.0001, -0.13)][::-1]
                    if False else [(0.0001, -0.14), (0.35, -0.14), (0.375, -0.11), (0.375, 0.03), (0.355, 0.06), (0.235, 0.07), (0.21, 0.045), (0.20, 0.0)], "#22211f", 30, (s * 0.86, y, 0.375), (s, 0, 0))
            r.torno([(0.205, 0.045), (0.19, 0.01), (0.08, 0.03), (0.06, 0.07), (0.0001, 0.075)], CROMO, 24, (s * 0.86, y, 0.375), (s, 0, 0))
    r.objeto("ruedas", "caucho", 0.8, suave=True)
    w = Pieza()
    o, n = v(-0.40, 0.44, 1.17), unit(v(0, -0.72, 0.62))
    w.toro(o, n, 0.185, 0.013, "#25231f", 28, 8)
    a = unit(np.cross(n, v(0, 0, 1)))
    b = np.cross(n, a)
    for t in (0.4, 2.74, 4.71):
        w.cilindro(o, o + (a * np.cos(t) + b * np.sin(t)) * 0.18, 0.010, "#25231f", lados=6)
    w.torno([(0.05, -0.01), (0.045, 0.012), (0.0001, 0.018)], "#2f2d28", 16, o, n)
    w.cilindro(o, o - n * 0.30, 0.022, "#25231f", lados=8)
    w.objeto("volante", "caucho", 0.7, suave=True)
    exportar("camioneta")
    vista_previa("camioneta", ((35, 15), (-120, 20)), muestras=8)


def carpa():
    for nombre, hund, color in (("carpa", 0.0, "#7d7a4a"), ("carpa_inundada", 1.0, "#6e7350"), ("carpa_b", 0.1, "#8d5a3a")):
        limpiar()
        L, W, H = 2.3, 1.7, 1.25
        rng = np.random.default_rng(3)
        p = Pieza()
        def lado(s):
            def f(a, b):
                y = (a - 0.5) * L
                x, z = s * W / 2 * (1 - b), H * b
                com = 4 * a * (1 - a)
                z -= com * b * (0.06 + 0.42 * hund)
                x -= s * 0.07 * np.sin(np.pi * b) * com * (1 + 2.5 * hund)
                q = v(x, y, max(z, 0.0))
                return q + v(0, 0, 1) * 0.02 * np.sin(a * 23 + b * 5) * b * (1 - b) * 4
            return f
        for s in (-1, 1):
            p.tela(lado(s), 8, 6, color)
        def fondo(a, b):
            w = W / 2 * (1 - b)
            return v((a - 0.5) * 2 * w, -L / 2 + 0.01, H * b)
        p.tela(fondo, 4, 6, color)
        for s in (-1, 1):       # solapas abiertas
            def sol(a, b, s=s):
                w = W / 2 * (1 - b)
                return v(s * (w - a * w * (0.35 + 0.5 * b)), L / 2 + 0.10 * a * (1 - b), H * b)
            p.tela(sol, 3, 5, color)
        ob = p.objeto("lona", "lona", 0.95, suave=True, sombra=0.12)
        p = Pieza()
        for y in (-L / 2, L / 2):
            p.cilindro((0, y, 0), (0, y, H + 0.08), 0.016, MADERA2, lados=7)
            sg = np.sign(y)
            p.cilindro((0, y, H + 0.04), (0, y + sg * 0.9, 0), 0.004, "#a89468", lados=4)
        for s in (-1, 1):
            for y in (-L / 2, 0, L / 2):
                p.cilindro((s * W / 2, y, 0.04), (s * (W / 2 + 0.28), y, 0), 0.004, "#a89468", lados=4)
        p.caja((0, 0, 0.012), (W / 2 - 0.05, L / 2, 0.012), "#4f4a38")
        p.objeto("armazon", "madera", 0.9)
        exportar(nombre)
    vista_previa("carpa", ((30, 20),), muestras=6)


def fogata():
    from arboles import roca, Mata
    rng = np.random.default_rng(6)
    P = []
    for i in range(10):           # piedras partidas, de caras a la vista
        a = i / 10 * 2 * np.pi + rng.normal() * 0.06
        r = rng.uniform(0.095, 0.135)
        ob = roca(f"p{i}", r, r * rng.uniform(0.75, 1.05), r * rng.uniform(0.70, 0.95), i + 20, 0.26, 0.085)
        ob.data.transform(Matrix.Translation((np.cos(a) * 0.45, np.sin(a) * 0.45, 0.02)) @ Matrix.Rotation(rng.random() * 6.28, 4, "Z"))
        P.append(ob)
    bpy.ops.object.select_all(action="DESELECT")
    for ob in P:
        ob.select_set(True)
    bpy.context.view_layer.objects.active = P[0]
    bpy.ops.object.join(); P[0].name = "piedras"
    def leno(m, a, b, r0, r1, corteza="corteza", tono=1.0):
        """Tronco cortado: corteza de siete lados y las dos tapas con anillos."""
        a, b = np.asarray(a, float), np.asarray(b, float)
        k = lambda i, j: 0.06 * np.sin(i * 2.4 + j)
        m.tallo([a, a * 0.6 + b * 0.4, b], [r0, (r0 + r1) / 2, r1], 8, corteza, 1, 0.9, k, tono)
        t = unit(b - a)
        x = unit(np.cross(t, v(0, 0, 1) if abs(t[2]) < 0.9 else v(1, 0, 0))); y = np.cross(t, x)
        for c, r, s in ((a, r0, -1), (b, r1, 1)):
            d = [x * np.cos(q) + y * np.sin(q) for q in np.linspace(0, 2 * np.pi, 9)]
            m.rejilla([[c + s * t * 0.004] * 9, [c + s * t * 0.002 + e * r * 0.97 for e in d]], [[(0.5, 0.5)] * 9, [(0.5 + 0.48 * np.cos(q), 0.5 + 0.48 * np.sin(q)) for q in np.linspace(0, 2 * np.pi, 9)]],
                      [[np.ones(3) * tono] * 9, [np.ones(3) * tono] * 9], [[t * s] * 9] * 2, "corte")
    m = Mata()
    for i in range(6):
        a = i * 1.1 + 0.3
        d = v(np.cos(a), np.sin(a), 0)
        leno(m, d * rng.uniform(0.28, 0.36) + v(0, 0, 0.04), d * -0.05 + v(0, 0, 0.17 + 0.02 * i), 0.044, 0.032, tono=0.45)
    m.objeto("lenos")
    b = Pieza()
    for i in range(26):
        q = v(*(rng.normal(size=2) * 0.11), rng.uniform(0.01, 0.05))
        b.caja(q, v(1, 1, 0.7) * rng.uniform(0.012, 0.028), "#c8501c", rot(rng.normal(size=3), rng.random() * 3))
    b.objeto("brasas", "brasa", 1.0)
    m = Mata()
    for i, (x, y) in enumerate(((0, 0), (0.18, 0.02), (0.09, 0.01), (0.05, 0.20))):
        z = 0.075 if i != 2 else 0.215
        leno(m, v(x - 0.08, y - 0.27, z), v(x - 0.08, y + 0.27, z + 0.01), 0.085, 0.078)
    m.objeto("lena").location = Vector((0.08, 0, 0))
    m = Mata()
    leno(m, v(-0.78, 0, 0.19), v(0.78, 0, 0.185), 0.205, 0.19)
    m.objeto("asiento")
    exportar("fogata")
    bpy.data.objects["asiento"].location.y = -1.2
    bpy.data.objects["lena"].location.x = 1.0
    vista_previa("fogata", ((20, 30),), muestras=8)


def cocina():
    """Cafetera, taza, canasta, navaja, cerveza, almohada, billetes, radio, lápiz, linterna."""
    AZUL, BORDE = "#4e6a86", "#23303c"
    p = Pieza()
    p.torno([(0.0001, 0), (0.085, 0), (0.088, 0.01), (0.080, 0.10), (0.062, 0.175), (0.058, 0.185, BORDE), (0.060, 0.19, BORDE), (0.052, 0.20), (0.030, 0.215), (0.0001, 0.220)], AZUL, 26)
    p.torno([(0.012, 0.218), (0.016, 0.232), (0.010, 0.245), (0.0001, 0.247)], "#b9a884", 12)
    p.tubo([v(0.070, 0, 0.105), v(0.105, 0, 0.13), v(0.125, 0, 0.175)], 0.017, AZUL, 10, 0.009)
    p.tubo([v(-0.060, 0, 0.175), v(-0.105, 0, 0.170), v(-0.120, 0, 0.12), v(-0.105, 0, 0.065), v(-0.078, 0, 0.055)], 0.0065, BORDE, 8)
    p.objeto("cafetera", "esmalte", 0.4, suave=True, sombra=0.08)
    for nombre, color in (("taza", AZUL), ("taza_clara", "#c9b48c")):      # la clara se ve con pura brasa
        p = Pieza()
        p.torno([(0.0001, 0.002), (0.034, 0.0), (0.038, 0.006), (0.0405, 0.078), (0.0415, 0.082, BORDE), (0.0385, 0.082, BORDE), (0.0365, 0.076, "#a89c82"), (0.035, 0.012, "#a89c82"), (0.0001, 0.010, "#a89c82")], color, 26)
        p.tubo([v(0.039, 0, 0.066), v(0.060, 0, 0.066), v(0.069, 0, 0.048), v(0.062, 0, 0.026), v(0.039, 0, 0.020)], 0.0048, color, 8)
        p.objeto(nombre, "esmalte", 0.4, suave=True, sombra=0.08)
    p = Pieza()
    p.torno([(0.0001, 0.066), (0.0372, 0.066)][::-1], "#23150c", 22)
    p.objeto("cafe", "cafe", 0.15)
    # canasta tejida
    p = Pieza()
    prof, prof2 = [], []
    for i in range(15):
        t = i / 14
        r = 0.13 + 0.035 * np.sin(t * 1.9)
        prof.append((r + 0.004 * (i % 2), t * 0.15, "#a07b48" if i % 2 else "#7f5c30"))
        prof2.append((r - 0.008, t * 0.15, "#6b4c28"))
    p.torno([(0.0001, 0.0, "#7f5c30")] + prof + prof2[::-1] + [(0.0001, 0.008, "#6b4c28")], "#a07b48", 30)
    p.toro((0, 0, 0.152), (0, 0, 1), 0.160, 0.008, "#b08a54", 32, 8)
    p.tubo([v(np.cos(t) * 0.158, 0, 0.15 + np.sin(t) * 0.17) for t in np.linspace(0, np.pi, 16)], 0.007, "#a07b48", 8)
    p.objeto("canasta", "mimbre", 0.85, suave=True)
    # navaja: mango y hoja
    p = Pieza()
    p.caja((0, -0.045, 0), (0.0075, 0.050, 0.011), "#6e3f22", bisel=0.004)
    for y in (-0.08, -0.01):
        p.cilindro((-0.0085, y, 0), (0.0085, y, 0), 0.0022, "#a8905a", lados=8)
    p.caja((0, 0.006, 0), (0.0078, 0.006, 0.0115), "#a8905a", bisel=0.002)
    h = [(0.0012, 0.010, -0.0095), (0.0012, 0.070, -0.0085), (0.0010, 0.092, 0.004), (0.0012, 0.060, 0.0085), (0.0012, 0.010, 0.0085)]
    a = [v(x, y, z) for x, y, z in h]
    b = [v(-x, y, z) for x, y, z in h]
    p._suma(a, [(0, 1, 2, 3, 4)], "#8f918c")
    p._suma(b, [(4, 3, 2, 1, 0)], "#8f918c")
    for i in range(5):
        j = (i + 1) % 5
        p._suma([a[i], b[i], b[j], a[j]], [(0, 1, 2, 3)], "#a3a49e")
    p.objeto("navaja", "metal", 0.35)
    # cerveza
    p = Pieza()
    p.torno([(0.0001, 0), (0.029, 0), (0.031, 0.006), (0.031, 0.045), (0.0313, 0.046, "#b89a5a"), (0.0313, 0.105, "#b89a5a"), (0.031, 0.106), (0.030, 0.125), (0.014, 0.165), (0.0125, 0.21), (0.0145, 0.212, "#a8905a"), (0.0145, 0.224, "#a8905a"), (0.0001, 0.225, "#a8905a")], "#4a2a14", 20)
    p.objeto("cerveza", "vidrio_marron", 0.2, suave=True)
    c = Campo(0.012, 0.05)
    c.caja(v(0, 0, 0.075), v(0.30, 0.20, 0.055), 0.05, color=srgb("#b5a58a"))
    c.elipsoide(v(0, 0, 0.075), v(0.27, 0.18, 0.095), color=srgb("#b5a58a"))
    c.deformar(lambda p: 0.010 * ruido3(p, 0.16, 2) + 0.004 * ruido3(p, 0.05, 3))
    from hornear import de_campo
    de_campo("almohada", c, "almohada", 420, 128)
    p = Pieza()
    for i in range(7):
        p.caja((0.002 * np.sin(i * 2), 0.002 * np.cos(i * 3), 0.0006 + i * 0.0013), (0.078, 0.033, 0.0005), "#8f9a74" if i % 2 else "#a3ab86", rot((0, 0, 1), 0.05 * np.sin(i * 5)))
    p.objeto("billetes", "papel", 0.9)
    p = Pieza()
    p.cilindro((0, -0.08, 0), (0, 0.07, 0), 0.0036, "#b8862c", lados=6)
    p.cilindro((0, 0.07, 0), (0, 0.088, 0), 0.0036, "#c9a878", 0.0006, lados=6)
    p.cilindro((0, -0.09, 0), (0, -0.08, 0), 0.0036, "#a8685a", lados=6)
    p.objeto("lapiz", "madera", 0.7)
    p = Pieza()
    p.torno([(0.0001, -0.16), (0.016, -0.16), (0.0165, -0.02), (0.018, 0.0), (0.030, 0.03), (0.031, 0.055), (0.027, 0.056), (0.0001, 0.05, "#d8c48c")], "#3f4a44", 20, (0, 0, 0), (0, 1, 0))
    p.objeto("linterna", "metal", 0.4, suave=True)
    exportar("cocina")
    for i, o in enumerate(list(bpy.context.scene.objects)):
        if o.name not in ("cafe",):
            o.location.x += i * 0.32
    bpy.context.view_layer.update()
    vista_previa("cocina", ((15, 25),), tam=1000, muestras=8)


def tela():
    """Plástico que cubre el contorno, hamaca, manta del claro."""
    p = Pieza()
    rng = np.random.default_rng(8)
    def f(a, b):
        x, y = (a - 0.5) * 1.9, (b - 0.5) * 2.5
        q = v(x, y, 0)
        z = 0.085 + 0.045 * ruido3(q, 0.55, 2, 3) + 0.018 * ruido3(q, 0.16, 5)
        orilla = min(a, 1 - a, b, 1 - b) * 9
        return v(x + 0.05 * np.sin(b * 11), y + 0.05 * np.sin(a * 9), max(0.012, z * min(1, orilla + 0.15)))
    p.tela(f, 18, 22, "#7f8a86")
    p.objeto("plastico", "plastico", 0.25, suave=True)
    p = Pieza()
    def g(a, b):
        t = a * 2 - 1
        w = 0.42 * (1 - 0.75 * t ** 6)
        s = b * 2 - 1
        return v(t * 1.55, s * w, 1.0 + 0.62 * t * t + 0.20 * s * s * (1 - t * t) + 0.01 * np.sin(b * 40))
    p.tela(g, 14, 6, "#8c5b3c")
    ob = p.objeto("hamaca", "tela_hamaca", 0.95, suave=True, sombra=0.08)
    aplicar(ob, "SOLIDIFY", thickness=0.008)
    p = Pieza()
    for s in (-1, 1):
        for k in range(5):
            p.cilindro((s * 1.54, (k - 2) * 0.045, 1.60), (s * 1.95, 0, 1.78), 0.004, "#a89468", lados=4)
        p.cilindro((s * 1.95, 0, 1.78), (s * 2.3, 0, 1.90), 0.010, "#a89468", lados=6)
    p.objeto("cuerdas", "cuerda", 0.95)
    exportar("telas")
    vista_previa("telas", ((20, 25),), muestras=6)


TODOS = dict(puesto=puesto, balanza=balanza, lampara_gas=lampara_gas, carton=carton, camioneta=camioneta, carpa=carpa,
             fogata=fogata, cocina=cocina, tela=tela)
if __name__ == "__main__":
    for n in [a for a in sys.argv[1:] if not a.startswith("--")] or TODOS:
        limpiar()
        TODOS[n]()
