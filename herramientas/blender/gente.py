"""Lyle y los recolectores en pijama. Mismo cuerpo base, ropa, cara y tamaño distintos.
Uso: gente.py <persona> <pose|cabeza>"""
import sys, os
sys.path.insert(0, os.path.dirname(__file__))
from persona import *
from cabeza import *
from dee import AGARRE
from posturas import POSTURAS

z = 0.875
SUELTO = dict(mano_i=((0.0, 0.16, -0.98), (0.9, -0.2, 0.0), MANO_SUELTA), mano_d=((0.0, 0.16, -0.98), (-0.9, -0.2, 0.0), MANO_SUELTA))
ALMOHADA_I = dict(brazo_i=((-0.52, 0.06, -0.85), (0.30, 0.82, -0.36)), mano_i=((0.42, 0.88, -0.05), (0.85, -0.3, -0.3), MANO_SUELTA))
PARADO = dict(pelvis=(0, 0, z), tronco=(0, 0, 1), tronco2=(0, 0.02, 1), frente=(0, 1, 0), cabeza=((0, 0.04, 1), (0, 1, -0.10)),
              brazo_d=((0.24, -0.02, -0.97), (0.0, 0.22, -0.97)),
              pierna_i=((-0.07, 0.03, -1), (-0.01, -0.05, -1), (-0.2, 0.98, -0.02)), pierna_d=((0.07, 0.03, -1), (0.01, -0.05, -1), (0.2, 0.98, -0.02)))


def con(base_, **kw):
    d = dict(base_); d.update(kw); return d


P0 = con(PARADO, **SUELTO, brazo_i=((-0.24, -0.02, -0.97), (0.0, 0.22, -0.97)))
POSES = {
    "parado": con(P0, **ALMOHADA_I),
    "camina_a": con(P0, **ALMOHADA_I, pelvis=(0, 0, z - 0.02), tronco=(0, 0.06, 1), brazo_d=((0.20, -0.34, -0.92), (0.0, 0.05, -1)),
                    pierna_i=((-0.05, 0.42, -0.91), (-0.01, -0.02, -1), (-0.1, 0.97, 0.22)), pierna_d=((0.05, -0.20, -0.98), (0.01, -0.52, -0.85), (0.1, 0.80, -0.59))),
    "camina_b": con(P0, **ALMOHADA_I, pelvis=(0, 0, z - 0.02), tronco=(0, 0.06, 1), brazo_d=((0.20, 0.30, -0.93), (0.0, 0.50, -0.86)),
                    pierna_d=((0.05, 0.42, -0.91), (0.01, -0.02, -1), (0.1, 0.97, 0.22)), pierna_i=((-0.05, -0.20, -0.98), (-0.01, -0.52, -0.85), (-0.1, 0.80, -0.59))),
    # prueba el suelo con la mano, como quien compra un colchón
    "palpa": con(P0, pelvis=(0, -0.16, 0.42), tronco=(0, 0.46, 0.88), tronco2=(0, 0.62, 0.78), frente=(0, 0.78, -0.62), frente_pelvis=(0, 0.9, -0.42),
                 cabeza=((0, 0.60, 0.80), (0.05, 0.80, -0.60)),
                 brazo_d=((0.12, 0.62, -0.77), (-0.05, 0.42, -0.90)), brazo_i=((-0.34, 0.55, -0.76), (0.45, 0.80, -0.30)),
                 pierna_i=((-0.50, 0.84, 0.18), (0.02, -0.38, -0.92), (-0.3, 0.95, -0.05)), pierna_d=((0.42, 0.62, -0.66), (0.05, -0.86, -0.50), (0.1, 0.45, -0.88)),
                 mano_d=((0, 0.96, -0.22), (0, -0.2, -1), MANO_PLANA), mano_i=((0.5, 0.8, -0.3), (0, 0, -1), MANO_SUELTA)),
    # mira debajo de la hamaca
    "mira_abajo": con(P0, pelvis=(0, -0.12, z - 0.10), tronco=(0, 0.62, 0.78), tronco2=(0, 0.92, 0.36), frente=(0, 0.36, -0.93), frente_pelvis=(0, 0.85, -0.5),
                      cabeza=((0, 0.70, -0.30), (0, 0.10, -0.99)),
                      brazo_i=((-0.25, 0.10, -0.96), (0.10, 0.10, -0.98)), brazo_d=((0.25, 0.10, -0.96), (-0.10, 0.10, -0.98)),
                      pierna_i=((-0.10, 0.16, -0.98), (-0.02, -0.14, -0.99), (-0.2, 0.98, -0.02)), pierna_d=((0.10, 0.16, -0.98), (0.02, -0.14, -0.99), (0.2, 0.98, -0.02))),
    # el ladrón, agachado con la navaja, y huyendo
    "roba": con(P0, pelvis=(0, -0.12, 0.38), tronco=(0, 0.55, 0.83), tronco2=(0, 0.72, 0.69), frente=(0, 0.72, -0.69), frente_pelvis=(0, 0.9, -0.42),
                cabeza=((0, 0.70, 0.72), (0.0, 0.74, -0.66)),
                brazo_i=((-0.20, 0.62, -0.76), (0.18, 0.55, -0.82)), brazo_d=((0.20, 0.62, -0.76), (-0.12, 0.62, -0.77)),
                pierna_i=((-0.36, 0.86, 0.22), (0.0, -0.46, -0.88), (-0.25, 0.95, -0.15)), pierna_d=((0.36, 0.86, 0.22), (0.0, -0.46, -0.88), (0.25, 0.95, -0.15)),
                mano_i=((0.1, 0.80, -0.6), (0.1, -0.6, -0.8), AGARRE), mano_d=((-0.1, 0.8, -0.6), (-0.1, -0.6, -0.8), AGARRE)),
    "huye": con(P0, pelvis=(0, 0, z - 0.06), tronco=(0, 0.30, 0.95), tronco2=(0, 0.36, 0.93), cabeza=((0, 0.20, 0.98), (0.0, 0.98, -0.15)),
                brazo_i=((-0.45, 0.35, -0.82), (0.72, 0.50, 0.48)), brazo_d=((0.45, 0.35, -0.82), (-0.72, 0.50, 0.40)),
                mano_i=((0.7, 0.1, 0.7), (0.2, -0.95, 0), MANO_PLANA), mano_d=((-0.7, 0.1, 0.7), (-0.2, -0.95, 0), MANO_PLANA),
                pierna_i=((-0.05, 0.72, -0.69), (-0.01, -0.30, -0.95), (-0.1, 0.99, 0.0)), pierna_d=((0.05, -0.28, -0.96), (0.01, -0.86, -0.50), (0.1, 0.45, -0.89))),
    # Lyle detrás de la tabla: las dos manos apoyadas
    "mostrador": con(P0, pelvis=(0, 0, 0.90), tronco=(0, 0.04, 1), tronco2=(0, 0.14, 0.99), cabeza=((0, 0.10, 0.99), (0, 0.98, -0.20)),
                     brazo_i=((-0.30, 0.36, -0.88), (0.12, 0.78, -0.60)), brazo_d=((0.30, 0.36, -0.88), (-0.12, 0.78, -0.60)),
                     mano_i=((0.18, 0.98, -0.05), (0, 0, -1), MANO_PLANA), mano_d=((-0.18, 0.98, -0.05), (0, 0, -1), MANO_PLANA)),
    "cuenta": con(P0, pelvis=(0, 0, 0.90), tronco=(0, 0.02, 1), tronco2=(0, 0.06, 1), cabeza=((0, 0.18, 0.98), (0, 0.93, -0.38)),
                  brazo_i=((-0.22, 0.20, -0.95), (0.42, 0.88, 0.22)), brazo_d=((0.22, 0.20, -0.95), (-0.42, 0.88, 0.22)),
                  mano_i=((0.55, 0.78, 0.25), (0.75, -0.55, 0.2), AGARRE), mano_d=((-0.62, 0.72, 0.28), (-0.7, -0.6, 0.2), AGARRE)),
    # al volante, derecho, con el cinturón puesto
    "volante": con(P0, pelvis=(0, 0, 0.0), tronco=(0, -0.10, 1), tronco2=(0, -0.02, 1), cabeza=((0, 0.03, 1), (0, 1, -0.04)),
                   brazo_i=((-0.30, 0.52, -0.80), (0.14, 0.95, 0.28)), brazo_d=((0.30, 0.52, -0.80), (-0.14, 0.95, 0.28)),
                   pierna_i=((-0.16, 0.98, 0.06), (-0.02, 0.62, -0.78), (-0.1, 0.7, 0.7)), pierna_d=((0.16, 0.98, 0.06), (0.02, 0.62, -0.78), (0.1, 0.7, 0.7)),
                   mano_i=((0.25, 0.80, 0.50), (0.45, 0.2, -0.8), AGARRE), mano_d=((-0.25, 0.80, 0.50), (-0.45, 0.2, -0.8), AGARRE)),
}

VISITA = con(AGARRE, menique=(-6, 3, 2, -40))        # el meñique que se quedó así
POSES.update({
    "mejor_lugar": POSTURAS["mejor_lugar"],           # la octava noche: todos en la misma postura
    # Lyle de pie, sin mesa: los brazos caídos, la cabeza un poco gacha
    "de_pie": con(P0, tronco2=(0, 0.05, 1), cabeza=((0, 0.10, 1), (0, 0.98, -0.18))),
    # dormido al volante, muy derecho, con el meñique aparte
    "al_volante": con(POSES["volante"], cabeza=((0.10, 0.16, 0.98), (0.05, 0.93, -0.36)),
                      mano_i=((0.25, 0.80, 0.50), (0.45, 0.2, -0.8), VISITA), mano_d=((-0.25, 0.80, 0.50), (-0.45, 0.2, -0.8), VISITA)),
})

GENTE = {
    "lyle": dict(alto=1.76, ancho=0.94, panza=0.012, cara=Cara("#b9835f", 0.94, 0.0, 1.12, 1.0, "#6b6258", bigote="#6b6258", ojeras=1.0, rubor=0.25),
                 arriba=("franela_roja", "#7d3b2e"), abajo=("mezclilla", "#47505c"), pies=("botas", "#3d3027"), gorra=("#3f5a4c", "#b9a77c"), pelo=("#7a7064", 0.022, 0.4)),
    "enorme": dict(alto=1.93, ancho=1.52, panza=0.085, cara=Cara("#c18c6b", 1.20, 1.0, 1.15, 0.6, "#4a2f1c", barba="#4a2f1c", barba_larga=1.0),
                   arriba=("pijama_rayas", "#a9a287"), abajo=("pijama_rayas", "#a9a287"), pies=("medias", "#7a4a3a"), pelo=("#4a2f1c", 0.03, 0.9)),
    "hamaca": dict(alto=1.84, ancho=0.86, panza=0.0, cara=Cara("#c49676", 0.90, 0.0, 1.25, 0.7, "#7a5a3c", orejas=1.25),
                   arriba=("pijama_lunares", "#b39a76"), abajo=("pijama_lunares", "#b39a76"), pies=("medias", "#5a6a72"), pelo=("#8a6a48", 0.05, 0.8), calva=1.0),
    "senora": dict(alto=1.57, ancho=1.16, panza=0.03, pecho=0.25, cara=Cara("#ad7a58", 1.06, 0.5, 0.92, 0.9, "#8a8276", rubor=0.5),
                   arriba=("pijama_cuadros", "#a9927a"), abajo=("pijama_cuadros", "#a9927a"), pies=("medias", "#8a6a7a"), pelo=("#9a948a", 0.015, 1.0), ruleros=True),
    "muchacho": dict(alto=1.76, ancho=0.84, panza=0.0, cara=Cara("#c99a78", 0.92, 0.0, 0.95, 0.05, "#33241a", rubor=0.5, ojeras=0.5),
                     arriba=("pijama_cohetes", "#7f93a0"), abajo=("pijama_cohetes", "#7f93a0"), pies=("descalzo", "#c99a78"), pelo=("#33241a", 0.05, 1.7), corte=0.05),
    "barbudo": dict(alto=1.74, ancho=1.12, panza=0.05, cara=Cara("#96653f", 1.08, 0.3, 1.2, 0.6, "#2b211b", barba="#2b211b", barba_larga=0.7),
                    arriba=("pijama_ovejas", "#6f8078"), abajo=("pijama_ovejas", "#6f8078"), pies=("botas", "#4a3a2a"), pelo=("#2b211b", 0.07, 1.1)),
    "flaco": dict(alto=1.70, ancho=0.80, panza=0.018, cara=Cara("#c08f72", 0.90, 0.0, 1.3, 1.0, "#a39a8a", orejas=1.3, bigote="#a39a8a", ojeras=0.9),
                  arriba=("calzon_largo", "#94402f"), abajo=("calzon_largo", "#94402f"), pies=("botas", "#4a3a2a"), pelo=("#a39a8a", 0.02, 0.5), calva=0.9),
}


def gorra(color, color2):
    c = Campo(0.004, 0.012)
    a, b = srgb(color), srgb(color2)
    o = v(0, -0.014, 0.062)
    c.elipsoide(o + v(0, 0, 0.012), v(0.088, 0.103, 0.082), color=a)
    c.semiespacio(o - v(0, 0, 0.012), v(0, 0, -1), k=0.004)
    c.elipsoide(o + v(0, 0.105, -0.004), v(0.066, 0.075, 0.007), color=a * 0.8, k=0.010)
    c.elipsoide(o + v(0, 0.060, 0.052), v(0.040, 0.044, 0.034), color=b, k=0.006, modo="pinta")
    c.elipsoide(o + v(0, 0, 0.095), v(0.007, 0.007, 0.005), color=a, k=0.003)
    return de_campo("gorra", c, "gorra", 420, 128, oclusion=0.5)


def bigote(color):
    c = Campo(0.003, 0.006)
    for sg in (-1, 1):
        c.cadena([v(sg * 0.004, 0.106, -0.044), v(sg * 0.020, 0.100, -0.049), v(sg * 0.036, 0.086, -0.062)], [0.0085, 0.0095, 0.004], color=srgb(color), k=0.006)
    c.deformar(lambda p: 0.0014 * np.sin(p[:, 0] * 900 + p[:, 2] * 300))
    return de_campo("bigote", c, "pelo", 200, 64)


def cabeza_de(n):
    g = GENTE[n]
    cara(n + "_seria", g["cara"], "seria", semilla=sum(map(ord, n)), triangulos=1300)
    cara(n + "_dormida", g["cara"], "dormida", semilla=sum(map(ord, n)), triangulos=1300)
    if n == "muchacho":
        cara(n + "_susto", g["cara"], "susto", semilla=sum(map(ord, n)), triangulos=1300)
    col, largo, vol = g["pelo"]
    pelo("pelo", col, largo, vol, semilla=len(n) + 3, triangulos=600, calva=g.get("calva", 0), ruleros=g.get("ruleros", False))
    if g.get("gorra"):
        gorra(*g["gorra"])
    if g["cara"].bigote:
        bigote(g["cara"].bigote)
    if g["cara"].barba:
        c = Campo(0.0036, 0.014)
        A, L = g["cara"].ancho, g["cara"].barba_larga
        cb = srgb(g["cara"].barba)
        c.elipsoide(v(0, 0.048, -0.098 - 0.02 * L), v(0.052 * A, 0.046, 0.032 + 0.028 * L), color=cb)
        for sg in (-1, 1):
            c.cadena([v(sg * 0.070 * A, 0.010, -0.020), v(sg * 0.062 * A, 0.030, -0.070), v(sg * 0.03, 0.055, -0.105)], [0.010, 0.020, 0.026], color=cb, k=0.016)
            c.cadena([v(sg * 0.004, 0.103, -0.045), v(sg * 0.024, 0.095, -0.052), v(sg * 0.036, 0.080, -0.075)], [0.007, 0.009, 0.010], color=cb, k=0.008)
        c.deformar(lambda p: 0.0026 * np.sin(np.arctan2(p[:, 0], p[:, 1] + .02) * 60 + p[:, 2] * 120 + 3 * ruido3(p, 0.04, 3)))
        de_campo("barba", c, "pelo_barba", 500, 128)
    exportar(n + "_cabeza")


def cuerpo_de(n, que):
    g, pose = GENTE[n], POSES[que]
    J = esqueleto(pose, g["alto"])
    if pose["pelvis"][2] > 0.8:      # altura de cadera según el largo de las piernas
        baja = min(J["tobillo_i"][2], J["tobillo_d"][2]) - 0.093 * J["s"]
        pose = con(pose, pelvis=(pose["pelvis"][0], pose["pelvis"][1], pose["pelvis"][2] - baja))
        J = esqueleto(pose, g["alto"])
    (ma, ca), (mb, cb) = g["arriba"], g["abajo"]
    pij = n != "lyle"
    de_campo("arriba", ropa_arriba(J, g["ancho"], g["panza"], 0.012, ca, tuple(np.array([int(ca[i:i + 2], 16) for i in (1, 3, 5)]) / 255 * 0.8),
                                      cuello="pijama", semilla=len(n), pecho=g.get("pecho", 0), paso=0.0075, faldon=0.09),
             ma, 1000, 256, botonera(J, ca, 0.09, boton="#c9bda2" if n != "flaco" else "#5a3a30", bolsillo=n not in ("flaco", "muchacho")))
    de_campo("abajo", ropa_abajo(J, g["ancho"], 0.012, cb, cb, semilla=len(n) + 2, paso=0.0078, corte=g.get("corte", 0)),
             mb, 780, 256, costuras(J, cb, n == "lyle"))
    tipo, cp = g["pies"]
    de_campo("pies", pies(J, tipo, cp, g["cara"].piel), "piel" if tipo == "descalzo" else "cuero", 400, 128)
    piel = srgb(g["cara"].piel) * v(1.0, 0.94, 0.90)
    for l in "id":
        D, N, dedos = pose["mano_" + l]
        fina = n == "lyle" or que in ("mejor_lugar", "al_volante")       # donde hay que ver el meñique
        c = Campo(0.0030 if fina else 0.0038, 0.01)
        mano(c, J["muneca_" + l], D, N, l, dedos, s=1.05 * J["s"] * (1.10 if que == "mejor_lugar" else 1.0), color=piel, grueso=0.8 + 0.25 * g["ancho"],
             unas=n == "lyle", menique_largo=1.35 if que in ("mejor_lugar", "al_volante") else 1.0)
        de_campo("mano_" + l, c, "piel", 700 if fina else 380, 128 if fina else 64, relajar=0, gasto=0.03)
        Dn, Nn = unit(D), unit(np.asarray(N, float) - (np.asarray(N, float) @ unit(D)) * unit(D))
        T = np.cross(Nn, Dn) if l == "i" else np.cross(Dn, Nn)
        M = np.eye(4)
        M[:3, 2], M[:3, 0] = T, Dn
        M[:3, 1] = np.cross(M[:3, 2], M[:3, 0])
        M[:3, 3] = J["muneca_" + l] + Dn * 0.085 + Nn * 0.034
        vacio("agarre_" + l, M)
    if que in ("parado", "camina_a", "camina_b"):
        M = np.eye(4)                # la almohada, apretada contra el costado
        M[:3, 2], M[:3, 0] = unit(v(-1, 0.04, 0.18)), unit(v(-0.05, -1, -0.08))
        M[:3, 1] = unit(np.cross(M[:3, 2], M[:3, 0]))      # sin espejo: si no, la luz le da por dentro
        M[:3, 0] = np.cross(M[:3, 1], M[:3, 2])
        M[:3, 3] = (J["hombro_i"] + J["codo_i"]) / 2 + v(0.055 - 0.03 * g["ancho"], 0.10, -0.115)
        vacio("almohada", M)
    if que == "volante":             # el cinturón, puesto
        B, C, M_ = J["Bc"], J["cuello"], J["medio"]
        def cinto(a, b):
            t = a
            p0 = J["hombro_i"] + B @ v(0.03, 0.02, 0.06)
            p1 = J["pelvis"] + v(0.17, 0.06, 0.03)
            q = p0 * (1 - t) + p1 * t + v(0, 1, 0) * (0.105 * np.sin(np.pi * min(1, t * 1.05 + 0.10)) + 0.045)
            d = unit(p1 - p0)
            return q + np.cross(d, v(0, 1, 0)) * (b - 0.5) * 0.050
        from taller import Pieza
        p = Pieza()
        p.tela(cinto, 26, 2, "#57534a")
        aplicar(p.objeto("cinturon", "cinta", 0.8, suave=True), "SOLIDIFY", thickness=0.003)
        p = Pieza()
        q = J["pelvis"] + v(0.16, 0.125, 0.04)
        p.caja(q, (0.018, 0.010, 0.026), "#8d8f8a", bisel=0.003)
        p.objeto("hebilla", "metal", 0.4)
    M = np.eye(4)
    M[:3, :3] = J["Bh"] * J["s"] * 1.05
    M[:3, 3] = J["craneo"]
    vacio("cabeza", M)
    exportar(f"{n}_{que}")


if __name__ == "__main__":
    n, que = sys.argv[1].split(":")
    limpiar()
    if que == "cabeza":
        cabeza_de(n)
        vista_previa(n + "_cabeza", ((0, 0), (45, 8)), tam=380, muestras=10)
    else:
        cuerpo_de(n, que)
        if not SIN_VISTA:
            antes = list(bpy.context.scene.objects)
            M = bpy.data.objects["cabeza"].matrix_world.copy()
            bpy.ops.import_scene.gltf(filepath=os.path.join(MODELOS, n + "_cabeza.glb"))
            for o in bpy.context.scene.objects:
                if o not in antes and o.type == "MESH":
                    dormido = que in ("mejor_lugar", "al_volante")
                    if ("dormida" in o.name) != dormido and ("cara" in o.name or "ojos" in o.name) or "susto" in o.name:
                        o.location.z = -50
                        bpy.data.objects.remove(o)
                        continue
                    o.parent = None
                    o.matrix_world = M
            vista_previa(f"{n}_{que}", ((180, 80), (120, 25)) if que == "mejor_lugar" else ((0, 5), (50, 10)), tam=460, muestras=8)
