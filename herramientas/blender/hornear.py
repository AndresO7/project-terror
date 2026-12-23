"""Pinta el relieve de un modelo fino en la textura de uno de pocos triángulos, como se hacía en PlayStation 2:
el color, los pliegues, la sombra de los huecos y una luz suave de arriba quedan dentro de la imagen."""
import os
import numpy as np
from scipy.ndimage import distance_transform_edt, gaussian_filter
from PIL import Image
from comun import *
from sdf import ruido3, unit, v

TEX_H = os.path.join(RAIZ, "vistas", "horneado", str(os.getpid()))      # una carpeta por proceso: el nombre del archivo queda dentro del .glb


def _uv(ob, margen):
    bpy.ops.object.select_all(action="DESELECT")
    bpy.context.view_layer.objects.active = ob
    ob.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=np.radians(72), island_margin=margen, area_weight=0.6, correct_aspect=True, scale_to_bounds=True)
    bpy.ops.object.mode_set(mode="OBJECT")


def hornear(ob, campo, tam, nombre, mat, color=None, oclusion=0.7, luz=0.9, gasto=0.06, colores=48, uv_listo=False):
    """Deja en ob un material «h_<mat>» con la textura horneada. color(p, n) -> lineal; si falta, el del campo."""
    if not uv_listo:
        _uv(ob, 3.0 / tam)
    me = ob.data
    me.calc_loop_triangles()
    nt = len(me.loop_triangles)
    li, vi = np.empty(nt * 3, np.int32), np.empty(nt * 3, np.int32)
    me.loop_triangles.foreach_get("loops", li); me.loop_triangles.foreach_get("vertices", vi)
    uv = np.empty(len(me.loops) * 2, np.float32); me.uv_layers.active.data.foreach_get("uv", uv)
    U = uv.reshape(-1, 2)[li].reshape(-1, 3, 2) * tam
    p, no = leer(ob)
    P3, N3 = p[vi].reshape(-1, 3, 3), no[vi].reshape(-1, 3, 3)
    pos, nor, hay = np.zeros((tam, tam, 3)), np.zeros((tam, tam, 3)), np.zeros((tam, tam), bool)
    for t in range(nt):
        a, b, c = U[t]
        lo, hi = np.floor(U[t].min(0) - 0.5).astype(int), np.ceil(U[t].max(0) + 0.5).astype(int)
        x, y = np.meshgrid(np.arange(lo[0], hi[0] + 1), np.arange(lo[1], hi[1] + 1))
        q = np.stack([x + 0.5, y + 0.5], -1).reshape(-1, 2)
        det = (b[0] - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (b[1] - a[1])
        if abs(det) < 1e-9:
            continue
        w1 = ((q[:, 0] - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (q[:, 1] - a[1])) / det
        w2 = ((b[0] - a[0]) * (q[:, 1] - a[1]) - (q[:, 0] - a[0]) * (b[1] - a[1])) / det
        W = np.stack([1 - w1 - w2, w1, w2], 1)
        d = W.min(1) > -0.02
        if not d.any():
            continue
        W, xx, yy = W[d], x.reshape(-1)[d] % tam, y.reshape(-1)[d] % tam
        pos[yy, xx], nor[yy, xx], hay[yy, xx] = W @ P3[t], W @ N3[t], True
    Q, N = pos[hay], nor[hay]
    N /= np.maximum(np.linalg.norm(N, axis=1, keepdims=True), 1e-9)
    e = campo.paso * 1.2
    def grad(q):
        return np.stack([campo.muestrear(campo.d, q + np.eye(3)[i] * e) - campo.muestrear(campo.d, q - np.eye(3)[i] * e) for i in range(3)], 1) / (2 * e)
    for _ in range(2):                    # del modelo de pocos triángulos a la superficie fina
        g = grad(Q); g /= np.maximum(np.linalg.norm(g, axis=1, keepdims=True), 1e-6)
        Q = Q - g * np.clip(campo.muestrear(campo.d, Q), -0.02, 0.02)[:, None]
    g = grad(Q); g /= np.maximum(np.linalg.norm(g, axis=1, keepdims=True), 1e-6)
    g = np.where((g * N).sum(1, keepdims=True) < 0.1, N, g)
    c = color(Q, g) if color else campo.muestrear(campo.col, Q)
    ao = np.ones(len(Q))
    for h, w in ((0.008, 0.30), (0.02, 0.35), (0.05, 0.35)):
        ao -= w * np.clip(1 - campo.muestrear(campo.d, Q + g * h) / h, 0, 1)
    hueco = np.clip(-campo.muestrear(campo.d, Q + g * 0.0) / e, 0, 1) * 0
    s = 1 - oclusion * (1 - np.clip(ao, 0, 1)) - hueco
    L = unit(v(0.15, 0.25, 0.95))
    s = s * (1 + luz * np.clip((g - N) @ L, -0.55, 0.55))              # solo el detalle: el volumen lo ilumina el juego
    s = s * (0.90 + 0.10 * g[:, 2]) * (1 + gasto * ruido3(Q, 0.10, 3, 3))
    c = np.clip(c * np.clip(s, 0.12, 1.6)[:, None], 0, 1)
    im = np.zeros((tam, tam, 3)); im[hay] = np.where(c <= 0.0031308, c * 12.92, 1.055 * c ** (1 / 2.4) - 0.055)
    j = distance_transform_edt(~hay, return_distances=False, return_indices=True)
    im = im[j[0], j[1]][::-1]
    os.makedirs(TEX_H, exist_ok=True)
    ruta = os.path.join(TEX_H, nombre + ".png")
    Image.fromarray((im * 255 + 0.5).astype(np.uint8)).quantize(colores, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).save(ruta)
    m = bpy.data.materials.new("h_" + mat)
    m.use_nodes = True
    n = m.node_tree.nodes.new("ShaderNodeTexImage")
    n.image = bpy.data.images.load(ruta); n.image.name = nombre; n.image.pack()
    m.node_tree.links.new(n.outputs["Color"], m.node_tree.nodes["Principled BSDF"].inputs["Base Color"])
    m.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = 0.9
    me.materials.clear(); me.materials.append(m)
    for at in list(me.color_attributes):
        me.color_attributes.remove(at)
    return ob


def de_campo(nombre, campo, mat, triangulos, tam=256, pintar=None, oclusion=0.7, relajar=1, **kw):
    """SDF -> pocos triángulos + textura horneada. Hace lo que desde_campo, al estilo de la consola."""
    vv, ff = campo.malla()
    ob = malla(nombre, vv, ff)
    if relajar:
        aplicar(ob, "SMOOTH", factor=0.5, iterations=relajar)
    if len(ff) > triangulos:
        aplicar(ob, "DECIMATE", ratio=triangulos / len(ff))
    ob.data.polygons.foreach_set("use_smooth", np.ones(len(ob.data.polygons), dtype=bool))
    fn = (lambda q, n: np.clip(pintar(q, n, campo.muestrear(campo.col, q)), 0, 1)) if pintar else None
    return hornear(ob, campo, tam, nombre, mat, fn, oclusion, **kw)
