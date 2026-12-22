"""Las posturas acostadas, en el marco del suelo: x este, y norte (cabeza), z arriba.
Una sola fuente para el cuerpo, para los hongos y, en el juego completo, para el cerro."""
import numpy as np
from persona import MANO_PLANA, MANO_SUELTA, MANO_PUNO

# La mano de siempre: bajo la mejilla y con el meñique aparte.
MANO_MEJILLA = dict(indice=(4, 6, 4, 5), medio=(3, 5, 4, 0), anular=(4, 6, 4, -4),
                    menique=(2, 4, 3, -58), pulgar=(42, 8, 8))

POSTURAS = {
    # De lado (izquierdo abajo), rodilla doblada, mano bajo la mejilla, meñique separado.
    "mejor_lugar": dict(
        pelvis=(0.00, 0.00, 0.145), tronco=(-0.10, 1, 0.02), tronco2=(0.10, 1, 0.0), frente=(1, 0, -0.10),
        cabeza=((0.16, 1, -0.04), (1, -0.16, -0.16)), cabeza_mueve=(0.0, 0.035, 0.035),
        hombro_i=(0.05, 0.05, 0.0), hombro_d=(-0.01, 0.0, 0.0),
        brazo_i=((0.93, -0.36, 0.02), (-0.36, 0.93, -0.02)),
        brazo_d=((-0.12, -0.98, 0.14), (0.16, -0.98, 0.10)),      # encima de la cadera, no dentro
        pierna_i=((0.02, -1, -0.10), (-0.26, -0.96, -0.02), (0.55, -0.80, 0.0)),
        pierna_d=((0.93, -0.34, -0.12), (-0.34, -0.93, -0.12), (0.45, -0.88, 0.0)),
        mano_i=((-0.20, 1, 0.0), (0, 0, 1), MANO_MEJILLA),
        mano_d=((0.14, -0.97, -0.20), (0.1, 0, -1), MANO_SUELTA)),
    # Dee en la tercera noche: boca arriba, tiesa, brazos cruzados. Una tabla.
    "dee_tabla": dict(
        pelvis=(0, 0, 0.12), tronco=(0, 1, 0), frente=(0, 0, 1), cabeza=((0, 1, 0.10), (0, -0.06, 1)),
        hombro_d=(0.0, 0.01, 0), hombro_i=(0.0, 0.01, 0),
        brazo_d=((-0.10, -0.96, 0.24), (0.74, 0.60, 0.26)), brazo_i=((0.10, -0.96, 0.24), (-0.74, 0.56, 0.38)),
        pierna_d=((0.05, -1, -0.03), (0.05, -1, -0.02), (-0.10, -0.30, 0.95)),
        pierna_i=((-0.05, -1, -0.03), (-0.05, -1, -0.02), (0.10, -0.30, 0.95)),
        mano_d=((0.72, 0.68, -0.10), (0, 0, -1), MANO_PLANA), mano_i=((-0.72, 0.68, -0.14), (0, 0, -1), MANO_PLANA)),
    # El jugador: tres maneras de dormir.
    "jugador_lado": dict(
        pelvis=(0, 0, 0.145), tronco=(0.16, 1, 0.02), tronco2=(-0.04, 1, 0), frente=(-1, 0, -0.10),
        cabeza=((-0.20, 1, -0.02), (-1, -0.20, -0.10)), cabeza_mueve=(0, 0.03, 0.03),
        hombro_d=(-0.05, 0.05, 0), hombro_i=(0.01, 0.0, 0),
        brazo_d=((-0.93, -0.30, 0.02), (-0.97, 0.22, -0.03)), brazo_i=((0.14, -0.98, -0.08), (-0.20, -0.97, -0.10)),
        pierna_d=((-0.66, -0.74, -0.10), (0.50, -0.86, -0.02), (-0.60, -0.80, 0)),
        pierna_i=((-0.90, -0.38, -0.14), (0.14, -0.98, -0.14), (-0.60, -0.80, 0)),
        mano_d=((-0.98, 0.10, 0), (0, 0, 1), MANO_SUELTA), mano_i=((-0.15, -0.98, -0.12), (0.1, 0, -1), MANO_SUELTA)),
    "jugador_boca_arriba": dict(
        pelvis=(0, 0, 0.12), tronco=(0, 1, 0), frente=(0, 0, 1), cabeza=((0.16, 1, 0.06), (0.25, -0.05, 1)),
        cabeza_mueve=(0, 0, 0.03),
        brazo_d=((-0.72, -0.69, -0.06), (-0.62, -0.78, -0.02)), brazo_i=((0.72, -0.69, -0.06), (0.62, -0.78, -0.02)),
        pierna_d=((-0.30, -0.95, -0.03), (-0.20, -0.98, -0.02), (-0.72, -0.45, 0.45)),
        pierna_i=((0.30, -0.95, -0.03), (0.20, -0.98, -0.02), (0.72, -0.45, 0.45)),
        mano_d=((-0.50, -0.86, 0), (0, 0, 1), MANO_SUELTA), mano_i=((0.50, -0.86, 0), (0, 0, 1), MANO_SUELTA)),
    # «Un brazo por encima de la cabeza, que es como duermo yo desde siempre.»
    "jugador_brazo": dict(
        pelvis=(0, 0, 0.12), tronco=(0.04, 1, 0), tronco2=(-0.05, 1, 0), frente=(0, 0, 1),
        cabeza=((-0.24, 1, 0.04), (-0.55, -0.05, 0.85)), cabeza_mueve=(-0.02, 0, 0.03), hombro_i=(0.02, 0, 0.02),
        brazo_i=((0.72, 0.69, 0.0), (-0.16, 0.98, 0.0)), brazo_d=((-0.72, -0.69, -0.06), (-0.10, -1.0, 0.0)),
        pierna_d=((-0.24, -0.97, -0.03), (-0.10, -0.99, -0.02), (-0.70, -0.55, 0.35)),
        pierna_i=((0.68, -0.73, -0.02), (-0.46, -0.89, -0.02), (0.35, -0.80, 0.35)),
        mano_i=((-0.52, 0.85, 0), (0, 0, 1), MANO_SUELTA), mano_d=((0.05, -1, 0), (0, 0, -1), MANO_SUELTA)),
    # Los del contorno matrimonial: uno ocupa casi todo.
    "matri_grande": dict(
        pelvis=(0, 0, 0.12), tronco=(0.08, 1, 0), frente=(0, 0, 1), cabeza=((0.1, 1, 0.06), (0.25, -0.05, 1)),
        cabeza_mueve=(0, 0, 0.04),
        brazo_d=((-0.90, 0.42, 0), (-0.35, 0.93, 0)), brazo_i=((0.99, 0.12, 0), (0.95, 0.30, 0)),
        pierna_d=((-0.55, -0.83, 0), (0.05, -1, 0), (-0.8, -0.5, 0.3)),
        pierna_i=((0.62, -0.78, 0), (0.35, -0.93, 0), (0.8, -0.5, 0.3)),
        mano_d=((-0.1, 1, 0), (0, 0, 1), MANO_SUELTA), mano_i=((0.98, 0.1, 0), (0, 0, 1), MANO_SUELTA)),
    "matri_chico": dict(
        pelvis=(0.80, -0.06, 0.145), tronco=(0.10, 1, 0), tronco2=(0.0, 1, 0), frente=(1, 0, -0.10),
        cabeza=((0.10, 1, -0.02), (1, -0.10, -0.10)), cabeza_mueve=(0, 0.02, 0.03),
        hombro_i=(0.05, 0.05, 0), brazo_i=((0.35, -0.93, 0), (0.30, 0.95, 0)), brazo_d=((0.10, -0.98, -0.08), (0.2, -0.97, -0.1)),
        pierna_i=((0.25, -0.96, -0.1), (-0.25, -0.96, 0), (0.5, -0.8, 0)),
        pierna_d=((0.35, -0.93, -0.14), (-0.25, -0.96, -0.14), (0.5, -0.8, 0)),
        mano_i=((0.0, 1, 0), (0, 0, 1), MANO_SUELTA), mano_d=((0.1, -0.98, -0.12), (0.1, 0, -1), MANO_SUELTA)),
}
