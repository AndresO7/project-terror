"""Dee: entre 45 y 50, robusta, cara ancha, risa fácil y cansancio viejo.
Uso: dee.py cabeza | <pose>. Cada pose es un .glb con el cuerpo y un vacío «cabeza»."""
import sys, os
sys.path.insert(0, os.path.dirname(__file__))
from persona import *
from cabeza import *
from posturas import POSTURAS

ALTO, ANCHO, PANZA, PECHO = 1.64, 1.20, 0.028, 0.18
CARA = Cara(piel="#c08a68", ancho=1.12, papada=0.6, edad=0.75, ceja="#5a4636", rubor=0.45, ojeras=0.6)
CALLE = dict(arriba="#8a3426", puno="#5c2219", abajo="#3f4a5c", pies="botas")
PIJAMA = dict(arriba="#8fa3a6", puno="#6d8388", abajo="#8fa3a6", pies="medias")

TAZA = dict(indice=(52, 78, 40, 2), medio=(56, 82, 42, 0), anular=(58, 84, 42, -2), menique=(-6, 6, 4, -34), pulgar=(30, 30, 20))
AGARRE = dict(indice=(48, 60, 30, 2), medio=(52, 62, 30, 0), anular=(54, 64, 30, -2), menique=(56, 66, 30, -4), pulgar=(30, 34, 22))

z0 = 0.885            # altura de la pelvis de pie
PIE = dict(pierna_i=((-0.07, 0.03, -1), (-0.01, -0.05, -1), (-0.20, 0.98, -0.02)),
           pierna_d=((0.07, 0.03, -1), (0.01, -0.05, -1), (0.20, 0.98, -0.02)))
POSES = {
    # de espaldas, agachada en el parche
    "agachada": (CALLE, dict(
        pelvis=(0, -0.10, 0.36), tronco=(0, 0.42, 0.90), tronco2=(0, 0.66, 0.75), frente=(0, 0.75, -0.66), frente_pelvis=(0, 0.9, -0.42),
        cabeza=((0, 0.45, 0.88), (0.0, 0.88, -0.45)),
        brazo_i=((-0.25, 0.55, -0.79), (0.22, 0.60, -0.76)), brazo_d=((0.25, 0.62, -0.74), (-0.16, 0.72, -0.66)),
        pierna_i=((-0.34, 0.86, 0.26), (-0.03, -0.52, -0.85), (-0.25, 0.95, -0.15)),
        pierna_d=((0.34, 0.86, 0.26), (0.03, -0.52, -0.85), (0.25, 0.95, -0.15)),
        mano_i=((0.1, 0.75, -0.66), (0.1, -0.6, -0.8), MANO_SUELTA), mano_d=((-0.1, 0.8, -0.6), (-0.1, -0.6, -0.8), AGARRE))),
    # de pie, contando billetes
    "billetes": (CALLE, dict(
        pelvis=(0, 0, z0), tronco=(0, 0.02, 1), tronco2=(0, 0.06, 1), frente=(0, 1, 0), cabeza=((0, 0.18, 0.98), (0, 0.94, -0.34)), **PIE,
        brazo_i=((-0.22, 0.20, -0.95), (0.42, 0.88, 0.22)), brazo_d=((0.22, 0.20, -0.95), (-0.42, 0.88, 0.22)),
        mano_i=((0.55, 0.78, 0.25), (0.75, -0.55, 0.2), AGARRE), mano_d=((-0.62, 0.72, 0.28), (-0.7, -0.6, 0.2), AGARRE))),
    # llega con dos cervezas
    "cervezas": (CALLE, dict(
        pelvis=(0, 0, z0), tronco=(0.01, 0, 1), tronco2=(0, 0.02, 1), frente=(0, 1, 0), cabeza=((0.05, 0.02, 1), (0, 1, -0.06)), **PIE,
        brazo_i=((-0.24, 0.16, -0.95), (0.05, 0.93, 0.32)), brazo_d=((0.26, 0.05, -0.96), (0.05, 0.62, -0.75)),
        mano_i=((0.12, 0.95, 0.25), (0.98, -0.05, 0.05), AGARRE), mano_d=((-0.02, 0.62, -0.78), (-0.98, 0, 0.05), AGARRE))),
    # de pie en el claro
    "pie": (CALLE, dict(
        pelvis=(0, 0, z0), tronco=(0, 0.0, 1), tronco2=(0, 0.03, 1), frente=(0, 1, 0), cabeza=((-0.03, 0.04, 1), (0, 1, -0.10)), **PIE,
        brazo_i=((-0.24, 0.02, -0.97), (-0.02, 0.24, -0.97)), brazo_d=((0.24, 0.02, -0.97), (0.02, 0.24, -0.97)),
        mano_i=((0.06, 0.16, -0.98), (0.9, -0.2, 0.0), MANO_SUELTA), mano_d=((-0.06, 0.16, -0.98), (-0.9, -0.2, 0.0), MANO_SUELTA))),
    # en pijama de patitos, brazos cruzados: «No digas nada.»
    "pijama_cruzada": (PIJAMA, dict(
        pelvis=(0, 0, z0 - 0.02), tronco=(0, -0.02, 1), tronco2=(0, 0.0, 1), frente=(0, 1, 0), cabeza=((0.0, 0.08, 1), (0, 0.99, -0.12)), **PIE,
        hombro_i=(0, 0.01, 0.01), hombro_d=(0, 0.01, 0.01),
        brazo_i=((-0.24, 0.42, -0.87), (0.82, 0.55, 0.16)), brazo_d=((0.24, 0.46, -0.85), (-0.82, 0.50, 0.28)),
        mano_i=((0.88, 0.05, 0.28), (0.05, -1, 0.0), MANO_PLANA), mano_d=((-0.88, 0.02, 0.10), (0.05, -1, 0.0), MANO_PLANA))),
    # sentada en un tronco con la taza: el meñique va aparte para poder moverlo
    "taza": (CALLE, dict(
        pelvis=(0, 0, 0.47), tronco=(0, 0.06, 1), tronco2=(0, 0.12, 0.99), frente=(0, 1, -0.05), cabeza=((-0.04, 0.10, 1), (0.10, 0.98, -0.14)),
        brazo_i=((-0.20, 0.34, -0.92), (0.10, 0.92, -0.30)), brazo_d=((0.40, 0.42, -0.81), (-0.34, 0.62, 0.70)),
        pierna_i=((-0.20, 0.97, 0.02), (0.02, 0.06, -1), (-0.2, 0.98, -0.02)), pierna_d=((0.22, 0.97, 0.02), (-0.02, 0.10, -1), (0.2, 0.98, -0.02)),
        mano_i=((0.25, 0.90, -0.30), (0, -0.25, -1), MANO_SUELTA), mano_d=((-0.66, 0.42, 0.62), (-0.62, -0.72, -0.12), TAZA))),
    "tabla": (PIJAMA, POSTURAS["dee_tabla"]),
    # se incorpora: dos cuadros entre la tabla y sentada
    "media": (PIJAMA, dict(
        pelvis=(0, 0, 0.125), tronco=(0, 0.90, 0.34), tronco2=(0, 0.80, 0.60), frente=(0, -0.55, 0.83), frente_pelvis=(0, -0.3, 0.95),
        cabeza=((0, 0.50, 0.86), (0, -0.88, 0.44)),
        brazo_i=((0.16, 0.12, -0.98), (0.06, -0.98, -0.16)), brazo_d=((-0.16, 0.12, -0.98), (-0.06, -0.98, -0.16)),
        pierna_i=((0.04, -1, 0.0), (0.04, -1, -0.02), (0.10, -0.30, 0.95)), pierna_d=((-0.04, -1, 0.0), (-0.04, -1, -0.02), (-0.10, -0.30, 0.95)),
        mano_i=((0.02, -1, -0.04), (0, 0, -1), MANO_PLANA), mano_d=((-0.02, -1, -0.04), (0, 0, -1), MANO_PLANA))),
    "sentada": (PIJAMA, dict(
        pelvis=(0, 0, 0.125), tronco=(0, 0.20, 0.98), tronco2=(0, -0.06, 0.99), frente=(0, -1, -0.06), frente_pelvis=(0, -1, 0.2),
        cabeza=((0.05, -0.10, 0.99), (0.1, -0.98, -0.16)),
        brazo_i=((0.26, -0.36, -0.90), (-0.02, -0.92, -0.30)), brazo_d=((-0.26, -0.36, -0.90), (0.02, -0.92, -0.30)),
        pierna_i=((0.10, -0.97, 0.12), (0.02, -0.98, -0.16), (0.10, -0.35, 0.93)), pierna_d=((-0.10, -0.97, 0.12), (-0.02, -0.98, -0.16), (-0.10, -0.35, 0.93)),
        mano_i=((-0.1, -0.97, -0.1), (0, 0.1, -1), MANO_SUELTA), mano_d=((0.1, -0.97, -0.1), (0, 0.1, -1), MANO_SUELTA))),
    "mejor_lugar": (CALLE, POSTURAS["mejor_lugar"]),
}


def franjas(J, color, z=((-0.150, 0.022), (-0.205, 0.009), (-0.095, 0.009))):
    """Franjas tejidas en el pecho y en los antebrazos."""
    col = srgb(color)

    def fn(p, n, c):
        q = (p - J["cuello"]) @ J["Bc"]
        t = np.zeros(len(p))
        lejos = np.min([np.abs((p - J["codo_" + l]) @ unit(J["muneca_" + l] - J["codo_" + l])) + 0 * p[:, 0] for l in "id"], 0)
        torso = np.abs(q[:, 0]) < 0.215
        for zc, w in z:
            zz = q[:, 2] - zc + 0.004 * np.sin(q[:, 0] * 260)
            t = np.maximum(t, (np.abs(zz) < w) * torso)
        for l in "id":
            a = p - J["codo_" + l]
            e = unit(J["muneca_" + l] - J["codo_" + l])
            h = a @ e
            r = np.linalg.norm(a - h[:, None] * e, axis=1)
            t = np.maximum(t, ((np.abs(h - 0.12) < 0.018) | (np.abs(h - 0.16) < 0.007)) * (r < 0.085))
        t = t[:, None] * 0.92
        lum = c.sum(1, keepdims=True) / max(c.sum(1).max(), 1e-6)
        return c * (1 - t) + col * t * np.clip(lum + 0.25, 0, 1)
    return fn


def construir(nombre):
    ropa, pose = POSES[nombre]
    J = esqueleto(pose, ALTO)
    pj = ropa is PIJAMA
    m_ar = material("pijama_patitos" if pj else "lana_chompa", ropa["arriba"], 0.94, vertice=True)
    m_ab = material("pijama_patitos" if pj else "mezclilla", ropa["abajo"], 0.94, vertice=True)
    m_pi = material("medias" if pj else "cuero", "#6b5a44", 0.8, vertice=True)
    m_ma = material("piel", CARA.piel, 0.8, vertice=True)
    desde_campo("arriba", ropa_arriba(J, ANCHO, PANZA, 0.014 if not pj else 0.011, ropa["arriba"], ropa["puno"],
                                      cuello="pijama" if pj else "alto", semilla=4, pecho=PECHO, paso=0.0065, faldon=0.045 if pj else 0.03),
                m_ar, 13000, None if pj else franjas(J, "#b99a6a"), oclusion=0.8)
    desde_campo("abajo", ropa_abajo(J, ANCHO, 0.011, ropa["abajo"], ropa["abajo"], semilla=6, paso=0.007), m_ab, 8000, oclusion=0.8)
    desde_campo("pies", pies(J, ropa["pies"], "#4a3524" if not pj else "#8a5a3a"), m_pi, 3500)
    piel = srgb(CARA.piel) * v(1.0, 0.94, 0.90)
    grande = 1.16 if nombre == "mejor_lugar" else 1.03
    for l in "id":
        D, N, dedos = pose["mano_" + l]
        fino = nombre in ("taza", "mejor_lugar")
        c = Campo(0.0026 if fino else 0.0034, 0.01)
        aparte = nombre == "taza" and l == "d"
        mano(c, J["muneca_" + l], D, N, l, dedos, s=grande, color=piel, grueso=1.12,
             menique_largo=1.35 if nombre == "mejor_lugar" and l == "i" else 1.0, unas=fino, sin=("menique",) if aparte else ())
        desde_campo("mano_" + l, c, m_ma, 6000 if fino else 3000, oclusion=0.7)
        if aparte:       # el meñique, con origen en su base
            c = Campo(0.0020, 0.008)
            mano(c, J["muneca_d"], D, N, l, dedos, s=grande, color=piel, grueso=1.12, solo="menique", unas=True, menique_largo=1.08)
            m = desde_campo("menique", c, m_ma, 1800, oclusion=0.5)
            Dn, Nn = unit(D), unit(np.asarray(N, float) - (np.asarray(N, float) @ unit(D)) * unit(D))
            T = np.cross(Dn, Nn)
            o = J["muneca_d"] + (Dn * DEDOS["menique"][1] + T * DEDOS["menique"][0]) * grande
            m.data.transform(Matrix.Translation(-Vector(o)))
            m.location = Vector(o)
            # marco de la taza: z hacia arriba, asa hacia la palma
            t = J["muneca_d"] + (Dn * 0.080 + Nn * 0.040 + T * 0.004) * grande
            M = np.eye(4)
            M[:3, 0], M[:3, 2] = unit(v(Dn[0], Dn[1], 0)), v(0, 0, 1)
            M[:3, 1] = np.cross(M[:3, 2], M[:3, 0])
            M[:3, 3] = t
            vacio("taza", M)
            M2 = np.eye(4)
            M2[:3, 0], M2[:3, 1], M2[:3, 2], M2[:3, 3] = T, Dn, np.cross(T, Dn), o
            vacio("eje_menique", M2)
        elif nombre in ("cervezas", "billetes"):
            Dn, Nn = unit(D), unit(np.asarray(N, float) - (np.asarray(N, float) @ unit(D)) * unit(D))
            T = np.cross(Nn, Dn) if l == "i" else np.cross(Dn, Nn)
            M = np.eye(4)
            M[:3, 2], M[:3, 0] = T, Dn
            M[:3, 1] = np.cross(M[:3, 2], M[:3, 0])
            M[:3, 3] = J["muneca_" + l] + (Dn * 0.082 + Nn * 0.034) * grande
            vacio("agarre_" + l, M)
    M = np.eye(4)
    M[:3, :3] = J["Bh"] * (ALTO / 1.70 * 1.06)
    M[:3, 3] = J["craneo"]
    vacio("cabeza", M)
    exportar("dee_" + nombre)
    return J


def cabeza_completa(solo=None):
    cs = []
    for i, e in enumerate(("dormida", "neutra", "susto", "sonrisa")):
        if solo is None or e == solo:
            cs += cara("dee_" + e, CARA, e, semilla=5, triangulos=10000)
    pelo("pelo", "#6a5442", 0.10)
    gorro("gorro")
    return cs


if __name__ == "__main__":
    que = sys.argv[1]
    limpiar()
    if que == "cabeza":
        cabeza_completa()
        exportar("dee_cabeza")
    else:
        J = construir(que)
        # para la vista previa se le pone la cabeza en su lugar
        cuerpo = list(bpy.context.scene.objects)
        M = bpy.data.objects["cabeza"].matrix_world.copy()
        if not SIN_VISTA:
            cabeza_completa({"tabla": "dormida", "mejor_lugar": "dormida", "taza": "sonrisa", "media": "neutra"}.get(que, "neutra"))
            for o in bpy.context.scene.objects:
                if o not in cuerpo and o.type == "MESH":
                    o.matrix_world = M
            acostada = que in ("tabla", "mejor_lugar", "media", "sentada")
            vistas = ((180, 88), (180, 35), (90, 20)) if acostada else ((0, 5), (45, 12), (180, 8))
            vista_previa("dee_" + que, vistas, tam=460, muestras=10)
