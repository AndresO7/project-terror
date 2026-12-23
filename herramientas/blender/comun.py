"""Lo compartido por todos los modelos: escena limpia, materiales, mallas,
exportar a .glb y vista previa en PNG (Cycles por CPU)."""
import math
import os
import sys

import bpy
import numpy as np
from mathutils import Matrix, Vector

RAIZ = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
MODELOS = os.path.join(RAIZ, "modelos")
VISTAS = os.path.join(RAIZ, "vistas")
SIN_VISTA = "--sin-vista" in sys.argv


def limpiar():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def srgb(c):
    """'#rrggbb' o tupla sRGB -> lineal."""
    if isinstance(c, str):
        c = [int(c.lstrip("#")[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    c = np.asarray(c, float)
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)


def material(nombre, color=(1, 1, 1), rugosidad=0.9, vertice=False, metal=0.0):
    m = bpy.data.materials.get(nombre)
    if m:
        return m
    m = bpy.data.materials.new(nombre)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    lin = tuple(srgb(color)) + (1,)
    b.inputs["Base Color"].default_value = lin
    b.inputs["Roughness"].default_value = rugosidad
    b.inputs["Metallic"].default_value = metal
    m.diffuse_color = lin
    if vertice:
        n = m.node_tree.nodes.new("ShaderNodeVertexColor")
        n.layer_name = "Color"
        m.node_tree.links.new(n.outputs["Color"], b.inputs["Base Color"])
    return m


def malla(nombre, verts, caras, mat=None, colores=None, uvs=None, suave=True, mats=None, indices=None):
    """colores: por vértice, lineal, (n,3). uvs: por vértice (n,2)."""
    me = bpy.data.meshes.new(nombre)
    me.from_pydata([tuple(map(float, p)) for p in verts], [], [tuple(map(int, f)) for f in caras])
    me.update()
    if colores is not None:
        at = me.color_attributes.new("Color", "FLOAT_COLOR", "POINT")
        c = np.ones((len(verts), 4), dtype=np.float32)
        c[:, :3] = colores
        at.data.foreach_set("color", c.ravel())
        me.color_attributes.active_color = at
    if uvs is not None:
        uv = me.uv_layers.new(name="UVMap")
        li = np.empty(len(me.loops), dtype=np.int32)
        me.loops.foreach_get("vertex_index", li)
        uv.data.foreach_set("uv", np.asarray(uvs, dtype=np.float32)[li].ravel())
    for m in (mats or ([mat] if mat else [])):
        me.materials.append(m)
    if indices is not None:
        me.polygons.foreach_set("material_index", np.asarray(indices, dtype=np.int32))
    if suave:
        me.polygons.foreach_set("use_smooth", np.ones(len(me.polygons), dtype=bool))
    ob = bpy.data.objects.new(nombre, me)
    bpy.context.scene.collection.objects.link(ob)
    return ob


def aplicar(ob, tipo, **kw):
    """Agrega un modificador y lo aplica."""
    m = ob.modifiers.new(tipo, tipo)
    for k, val in kw.items():
        setattr(m, k, val)
    dg = bpy.context.evaluated_depsgraph_get()
    me = bpy.data.meshes.new_from_object(ob.evaluated_get(dg), preserve_all_data_layers=True, depsgraph=dg)
    ob.modifiers.clear()
    viejo = ob.data
    ob.data = me
    bpy.data.meshes.remove(viejo)
    return ob


def leer(ob):
    me = ob.data
    n = len(me.vertices)
    p, no = np.empty(n * 3, np.float32), np.empty(n * 3, np.float32)
    me.vertices.foreach_get("co", p)
    me.vertices.foreach_get("normal", no)
    return p.reshape(-1, 3).astype(float), no.reshape(-1, 3).astype(float)


def desde_campo(nombre, campo, mat, triangulos=None, pintar=None, oclusion=0.65, relajar=0, franja=None):
    """SDF -> malla decimada con color por vértice. pintar(p, n, c) -> c.
    franja(p) -> (n,3): dos coordenadas (van en la UV) y cuál de las dos manda (alfa); las franjas las dibuja el shader."""
    vv, ff = campo.malla()
    ob = malla(nombre, vv, ff, mat)
    if relajar:
        aplicar(ob, "SMOOTH", factor=0.5, iterations=relajar)
    if triangulos and len(ff) > triangulos:
        aplicar(ob, "DECIMATE", ratio=triangulos / len(ff))
    p, n = leer(ob)
    c = campo.colorear(p, n, oclusion)
    if pintar:
        c = pintar(p, n, c)
    me = ob.data
    at = me.color_attributes.get("Color") or me.color_attributes.new("Color", "FLOAT_COLOR", "POINT")
    cc = np.ones((len(p), 4), np.float32)
    cc[:, :3] = np.clip(c, 0, 1)
    if franja:
        f = franja(p)
        cc[:, 3] = f[:, 2]
        li = np.empty(len(me.loops), np.int32)
        me.loops.foreach_get("vertex_index", li)
        me.uv_layers.new(name="UVMap").data.foreach_set("uv", f[li, :2].astype(np.float32).ravel())
    at.data.foreach_set("color", cc.ravel())
    me.color_attributes.active_color = at
    me.polygons.foreach_set("use_smooth", np.ones(len(me.polygons), dtype=bool))
    return ob


def vacio(nombre, matriz, padre=None):
    e = bpy.data.objects.new(nombre, None)
    e.empty_display_size = 0.05
    e.matrix_world = Matrix(matriz)
    bpy.context.scene.collection.objects.link(e)
    if padre:
        e.parent = padre
    return e


def triangulos():
    return sum(sum(len(p.vertices) - 2 for p in o.data.polygons)
               for o in bpy.context.scene.objects if o.type == "MESH")


def exportar(nombre):
    os.makedirs(MODELOS, exist_ok=True)
    ruta = os.path.join(MODELOS, nombre + ".glb")
    tr = triangulos()
    bpy.ops.export_scene.gltf(
        filepath=ruta, export_format="GLB", export_apply=True, export_yup=True,
        export_vertex_color="ACTIVE", export_all_vertex_colors=False, export_animations=False,
        export_materials="EXPORT", export_tangents=False)
    print(f"[modelo] {nombre}: {tr} triángulos, {os.path.getsize(ruta) / 1024:.0f} KB")
    return ruta


def _caja_escena():
    pts = [o.matrix_world @ Vector(c) for o in bpy.context.scene.objects if o.type == "MESH" for c in o.bound_box]
    a = np.array([list(p) for p in pts])
    return a.min(0), a.max(0)


def vista_previa(nombre, vistas=((35, 20),), tam=420, foco=None, radio=None, muestras=10):
    """Una tira de PNG con la escena vista desde cada (giro, altura) en grados."""
    if SIN_VISTA:
        return
    from PIL import Image
    os.makedirs(VISTAS, exist_ok=True)
    esc = bpy.context.scene
    lo, hi = _caja_escena()
    c = (lo + hi) / 2 if foco is None else np.asarray(foco, float)
    r = radio or np.linalg.norm(hi - lo) / 2
    esc.render.engine = "CYCLES"
    esc.cycles.device = "CPU"
    esc.cycles.samples = muestras
    esc.cycles.use_denoising = False
    esc.cycles.max_bounces = 2
    esc.render.resolution_x = esc.render.resolution_y = tam
    esc.view_settings.view_transform = "Standard"
    w = bpy.data.worlds.new("m")
    w.use_nodes = True
    w.node_tree.nodes["Background"].inputs[0].default_value = (0.32, 0.34, 0.36, 1)
    esc.world = w
    sol = bpy.data.objects.new("sol", bpy.data.lights.new("sol", "SUN"))
    sol.data.energy = 3.0
    sol.data.angle = 0.1
    esc.collection.objects.link(sol)
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    cam.data.type = "ORTHO"
    cam.data.ortho_scale = 2 * r
    cam.data.clip_start, cam.data.clip_end = 0.001, 100
    esc.collection.objects.link(cam)
    esc.camera = cam
    tiras = []
    for i, (giro, alto) in enumerate(vistas):
        g, h = math.radians(giro), math.radians(alto)
        # giro 0 = de frente (cámara en +y mirando a -y)
        d = Vector((math.sin(g) * math.cos(h), math.cos(g) * math.cos(h), math.sin(h)))
        cam.location = Vector(c) + d * (r * 3 + 1)
        cam.rotation_euler = d.to_track_quat("Z", "Y").to_euler()
        ds = Vector((math.sin(g + 0.7), math.cos(g + 0.7), 1.0))
        sol.rotation_euler = ds.to_track_quat("Z", "Y").to_euler()
        ruta = os.path.join(VISTAS, f"_{nombre}_{os.getpid()}_{i}.png")
        esc.render.filepath = ruta
        bpy.ops.render.render(write_still=True)
        tiras.append(Image.open(ruta).convert("RGB"))
        os.remove(ruta)
    im = Image.new("RGB", (tam * len(tiras), tam))
    for i, t in enumerate(tiras):
        im.paste(t, (i * tam, 0))
    im.save(os.path.join(VISTAS, nombre + ".png"))
    for o in (sol, cam):
        bpy.data.objects.remove(o)
