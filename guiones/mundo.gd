class_name Mundo
extends Node3D
## Terreno, árboles, luz y colisiones simples. Sin motor de física: el suelo es una función,
## los troncos son círculos y se puede subir a las plataformas bajas. Así el autopiloto
## camina igual con ventana, sin ventana y acelerado.

var ruido := FastNoiseLite.new()
var relieve := 0.35
var hondos: Array[Dictionary] = []      ## {c: Vector2, r, h}
var caminos: Array = []                 ## [PackedVector2Array, ancho]
var musgos: Array[Dictionary] = []      ## {c, r, f}
var planos: Array[Dictionary] = []      ## zonas aplanadas {c, r, y}
var obstaculos: Array[Vector3] = []     ## x, z, radio
var plataformas: Array[Dictionary] = [] ## {tipo: "disco"|"tira", ...}
var limites := Rect2(-30, -30, 60, 60)
var env: Environment
var sol: DirectionalLight3D
var arboles: Array[Vector3] = []
var rng := RandomNumberGenerator.new()


func _init() -> void:
	ruido.seed = 1993
	ruido.frequency = 0.045
	ruido.fractal_octaves = 3
	rng.seed = 1993


func _ready() -> void:
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.fog_enabled = true
	env.fog_light_energy = 1.0
	env.ssao_enabled = true
	env.ssao_radius = 0.6
	env.ssao_intensity = 1.6
	env.ssao_light_affect = 0.15
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	sol = DirectionalLight3D.new()
	sol.shadow_enabled = true
	sol.directional_shadow_max_distance = 42.0
	sol.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sol.shadow_blur = 1.2
	sol.light_angular_distance = 0.6
	sol.shadow_normal_bias = 3.0
	sol.shadow_bias = 0.05
	add_child(sol)


# ------------------------------------------------------------ altura
func suave(a: float, b: float, x: float) -> float:
	var t := clampf((x - a) / (b - a), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


func altura(x: float, z: float) -> float:
	var y := ruido.get_noise_2d(x, z) * relieve * 1.6 + ruido.get_noise_2d(x * 4.0 + 90.0, z * 4.0) * relieve * 0.14
	for p in planos:
		var d := Vector2(x, z).distance_to(p.c)
		y = lerpf(p.y, y, suave(p.r * 0.7, p.r * 1.35, d))
	for h in hondos:
		var d := Vector2(x, z).distance_to(h.c) / float(h.r)
		if d < 1.6 and h.get("plano", false):      # fondo plano (cabe un cuerpo) y paredes que se ven
			y -= float(h.h) * (1.0 - suave(0.34, 1.02, d))
			y += float(h.h) * 0.10 * exp(-pow((d - 1.10) / 0.16, 2.0))
		elif d < 1.6:
			y -= float(h.h) * exp(-d * d * 2.2)
			y += float(h.h) * 0.16 * exp(-pow((d - 1.05) / 0.28, 2.0))
	for c in caminos:
		var d := _dist_linea(c[0], Vector2(x, z))
		if d < c[1] * 2.0:
			y -= 0.05 * (1.0 - suave(c[1] * 0.5, c[1], d))
	return y


func _dist_linea(l: PackedVector2Array, p: Vector2) -> float:
	var m := 1e9
	for i in l.size() - 1:
		m = minf(m, p.distance_to(Geometry2D.get_closest_point_to_segment(p, l[i], l[i + 1])))
	return m


## Altura donde se apoyan los pies: el suelo o una plataforma a la que se pueda subir.
func pisar(x: float, z: float, y_actual: float) -> float:
	var y := altura(x, z)
	for p in plataformas:
		var h := _altura_plataforma(p, x, z)
		if h > y and h <= y_actual + 0.52:
			y = h
	return y


func _altura_plataforma(p: Dictionary, x: float, z: float) -> float:
	var q := Vector2(x, z)
	if p.tipo == "disco":
		return p.y if q.distance_to(p.c) < p.r else -1e9
	var c := Geometry2D.get_closest_point_to_segment(q, p.a, p.b)
	var d := q.distance_to(c)
	if d > p.r:
		return -1e9
	return float(p.y) - 0.22 * pow(d / float(p.r), 2.0)


## Empuja al caminante fuera de troncos y plataformas altas.
func empujar(pos: Vector3, r := 0.28) -> Vector3:
	for o in obstaculos:
		var d := Vector2(pos.x - o.x, pos.z - o.y)
		var m := o.z + r
		if d.length_squared() < m * m:
			var e := d.normalized() * m if d.length() > 0.001 else Vector2(m, 0)
			pos.x = o.x + e.x
			pos.z = o.y + e.y
	for p in plataformas:
		if float(p.y) > pos.y + 0.52:
			var q := Vector2(pos.x, pos.z)
			var c: Vector2 = p.c if p.tipo == "disco" else Geometry2D.get_closest_point_to_segment(q, p.a, p.b)
			var m := float(p.r) + r * 0.5
			var d := q - c
			if d.length() < m:
				var e := (d.normalized() if d.length() > 0.001 else Vector2.RIGHT) * m
				pos.x = c.x + e.x
				pos.z = c.y + e.y
	pos.x = clampf(pos.x, limites.position.x, limites.end.x)
	pos.z = clampf(pos.z, limites.position.y, limites.end.y)
	return pos


# ------------------------------------------------------------ construir
func terreno(tam := 84.0, paso := 0.5, centro := Vector2.ZERO) -> MeshInstance3D:
	var n := int(tam / paso) + 1
	var vs := PackedVector3Array(); vs.resize(n * n)
	var ns := PackedVector3Array(); ns.resize(n * n)
	var cs := PackedColorArray(); cs.resize(n * n)
	var uv := PackedVector2Array(); uv.resize(n * n)
	var ta := PackedFloat32Array(); ta.resize(n * n * 4)
	var hs := PackedFloat32Array(); hs.resize(n * n)
	for j in n:
		for i in n:
			var x := centro.x - tam / 2 + i * paso
			var z := centro.y - tam / 2 + j * paso
			hs[j * n + i] = altura(x, z)
	for j in n:
		for i in n:
			var k := j * n + i
			var x := centro.x - tam / 2 + i * paso
			var z := centro.y - tam / 2 + j * paso
			vs[k] = Vector3(x, hs[k], z)
			var hx := hs[j * n + mini(i + 1, n - 1)] - hs[j * n + maxi(i - 1, 0)]
			var hz := hs[mini(j + 1, n - 1) * n + i] - hs[maxi(j - 1, 0) * n + i]
			ns[k] = Vector3(-hx, 2.0 * paso, -hz).normalized()
			uv[k] = Vector2(x, z)
			var t := Vector3(2.0 * paso, hx, 0).normalized()
			ta[k * 4] = t.x; ta[k * 4 + 1] = t.y; ta[k * 4 + 2] = t.z; ta[k * 4 + 3] = -1.0
			cs[k] = _color_suelo(x, z)
	var idx := PackedInt32Array()
	idx.resize((n - 1) * (n - 1) * 6)
	var q := 0
	for j in n - 1:
		for i in n - 1:
			var a := j * n + i
			for v in [a, a + 1, a + n + 1, a, a + n + 1, a + n]:
				idx[q] = v
				q += 1
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = vs
	arr[Mesh.ARRAY_NORMAL] = ns
	arr[Mesh.ARRAY_TANGENT] = ta
	arr[Mesh.ARRAY_COLOR] = cs
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mi := MeshInstance3D.new()
	mi.name = "terreno"
	mi.mesh = m
	var mat := ShaderMaterial.new()
	mat.shader = load("res://materiales/terreno.gdshader")
	for t in ["suelo", "suelo_n", "musgo", "musgo_n", "grano"]:
		mat.set_shader_parameter(t, Materiales.tex(t))
	mi.material_override = mat
	add_child(mi)
	return mi


func _color_suelo(x: float, z: float) -> Color:
	var m := 0.18 + 0.30 * ruido.get_noise_2d(x * 1.7 + 300.0, z * 1.7)
	for g in musgos:
		m = maxf(m, float(g.f) * (1.0 - suave(float(g.r) * 0.75, float(g.r) * 1.2, Vector2(x, z).distance_to(g.c))))
	var k := 0.0
	for c in caminos:
		k = maxf(k, 1.0 - suave(c[1] * 0.45, c[1] * 0.95, _dist_linea(c[0], Vector2(x, z))))
	var b := 0.0
	for h in hondos:
		var d := Vector2(x, z).distance_to(h.c) / float(h.r)
		b = maxf(b, (1.0 - suave(0.45, 0.95, d)) if h.get("plano", false) else 0.95 * exp(-d * d * 3.4))
	return Color(clampf(m, 0, 1), k, b)


func poner(nodo: Node3D, x: float, z: float, giro := 0.0, escala := 1.0, hundir := 0.0) -> Node3D:
	add_child(nodo)
	nodo.position = Vector3(x, altura(x, z) - hundir, z)
	nodo.rotation.y = giro
	nodo.scale = Vector3.ONE * escala
	return nodo


## Siembra abetos sin cuadrícula: al azar, con separación, fuera de las zonas libres.
func bosque(n: int, area: Rect2, separacion: float, libre: Callable, radio_lejos := 26.0, foco := Vector2.ZERO) -> void:
	var mallas := {}
	for i in range(1, 5):
		mallas[i] = {}
		for p in ["tronco", "ramas", "muertas"]:
			mallas[i][p] = Materiales.malla("abeto_%d" % i, p)
	var mats := {"tronco": Materiales.crear("corteza"), "ramas": Materiales.crear("rama_abeto"), "muertas": Materiales.crear("rama_seca")}
	var radios := {1: 0.52, 2: 0.40, 3: 0.68, 4: 0.17}
	var puestos := 0
	for intento in n * 30:
		if puestos >= n:
			break
		var x := rng.randf_range(area.position.x, area.end.x)
		var z := rng.randf_range(area.position.y, area.end.y)
		var v: int = [1, 1, 2, 2, 3, 4, 4][rng.randi_range(0, 6)]
		var e := rng.randf_range(0.8, 1.25)
		var r: float = radios[v] * e
		if not libre.call(x, z, r):
			continue
		var choca := false
		for a in arboles:
			if Vector2(a.x - x, a.y - z).length() < separacion * (0.55 if v == 4 else 1.0) + r + a.z:
				choca = true
				break
		if choca:
			continue
		arboles.append(Vector3(x, z, r))
		obstaculos.append(Vector3(x, z, r * 1.12))
		var nodo := Node3D.new()
		poner(nodo, x, z, rng.randf() * TAU, e, 0.05)
		var lejos := Vector2(x, z).distance_to(foco) > radio_lejos
		for p in mats:
			if lejos and p == "muertas":
				continue
			var mi := MeshInstance3D.new()
			mi.mesh = mallas[v][p]
			mi.material_override = mats[p]
			if lejos and p == "ramas":
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.lod_bias = 1.4 if not lejos else 0.6
			nodo.add_child(mi)
		puestos += 1


## Esparce una malla pequeña por el suelo con MultiMesh.
func esparcir(malla: Mesh, mat: Material, n: int, centro: Vector2, radio: float, escala: Vector2, libre := Callable(), sombra := false, acostar := true, sube := 0.0) -> MultiMeshInstance3D:
	var ts: Array[Transform3D] = []
	for i in n:
		var a := rng.randf() * TAU
		var r := radio * sqrt(rng.randf())
		var x := centro.x + cos(a) * r
		var z := centro.y + sin(a) * r
		if libre.is_valid() and not libre.call(x, z, 0.1):
			continue
		var b := Basis(Vector3.UP, rng.randf() * TAU)
		if acostar:
			var h := 0.15
			var no := Vector3(altura(x - h, z) - altura(x + h, z), 2 * h, altura(x, z - h) - altura(x, z + h)).normalized()
			b = Basis(Quaternion(Vector3.UP, no)) * b
			b = b * Basis.from_euler(Vector3(rng.randf_range(-0.25, 0.25), 0, rng.randf_range(-0.25, 0.25)))
		ts.append(Transform3D(b.scaled(Vector3.ONE * rng.randf_range(escala.x, escala.y)), Vector3(x, altura(x, z) + sube, z)))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = malla
	mm.instance_count = ts.size()
	for i in ts.size():
		mm.set_instance_transform(i, ts[i])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if sombra else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


## Sotobosque completo alrededor de un punto: hojas, agujas, pasto, helechos, piedras.
func sotobosque(centro: Vector2, radio: float, libre: Callable, densidad := 1.0) -> void:
	var hojas := Materiales.crear("hojas")
	var area := PI * radio * radio
	for i in 4:
		esparcir(Materiales.malla("plantas", "hoja_%d" % i), hojas, int(area * 1.9 * densidad), centro, radio, Vector2(0.6, 1.15), libre, true, true, 0.012)
	esparcir(Materiales.malla("plantas", "agujas"), Materiales.crear("agujas"), int(area * 2.2 * densidad), centro, radio, Vector2(0.9, 2.2), libre, false, true, 0.004)
	esparcir(Materiales.malla("plantas", "pasto"), Materiales.crear("pasto"), int(area * 0.22 * densidad), centro, radio, Vector2(0.45, 0.95), libre, false, false)
	esparcir(Materiales.malla("plantas", "helecho"), Materiales.crear("helecho"), int(area * 0.085 * densidad), centro, radio * 1.25, Vector2(0.55, 1.15), libre, true, false)
	for i in 3:
		esparcir(Materiales.malla("plantas", "piedra_%d" % i), Materiales.crear("piedra"), int(area * 0.012 * densidad), centro, radio * 1.2, Vector2(0.5, 1.1), libre, true, true, -0.04)


# ------------------------------------------------------------ luz
const LUCES := {
	# sol(color, energía, altura, rumbo), ambiente(color, energía), cielo, niebla(color, densidad)
	"tarde": {"sol": [Color(1.0, 0.72, 0.42), 5.2, 17.0, -128.0], "amb": [Color(0.64, 0.61, 0.54), 1.65], "cielo": Color(1.0, 0.78, 0.48), "niebla": [Color(0.86, 0.62, 0.36), 0.013], "hongo": 0.24},
	"anochecer": {"sol": [Color(0.55, 0.50, 0.62), 0.45, 9.0, 80.0], "amb": [Color(0.34, 0.40, 0.56), 0.42], "cielo": Color(0.20, 0.22, 0.32), "niebla": [Color(0.13, 0.14, 0.21), 0.022], "hongo": 0.80},
	"lluvia": {"sol": [Color(0.45, 0.55, 0.75), 0.42, 55.0, 30.0], "amb": [Color(0.28, 0.36, 0.50), 0.40], "cielo": Color(0.085, 0.110, 0.165), "niebla": [Color(0.04, 0.052, 0.078), 0.028], "hongo": 1.00},
	"amanecer": {"sol": [Color(0.80, 0.82, 0.90), 1.9, 16.0, -50.0], "amb": [Color(0.52, 0.60, 0.70), 1.30], "cielo": Color(0.66, 0.72, 0.76), "niebla": [Color(0.46, 0.52, 0.57), 0.026], "hongo": 0.45},
	"tarde_gris": {"sol": [Color(1.0, 0.88, 0.68), 2.6, 34.0, 40.0], "amb": [Color(0.62, 0.63, 0.58), 1.40], "cielo": Color(0.78, 0.74, 0.62), "niebla": [Color(0.58, 0.56, 0.47), 0.016], "hongo": 0.36},
	"noche": {"sol": [Color(0.50, 0.62, 0.86), 0.62, 48.0, -35.0], "amb": [Color(0.24, 0.32, 0.48), 0.30], "cielo": Color(0.018, 0.024, 0.045), "niebla": [Color(0.014, 0.018, 0.032), 0.030], "hongo": 1.00},
	"atardecer": {"sol": [Color(1.0, 0.60, 0.33), 4.3, 15.0, 28.0], "amb": [Color(0.70, 0.56, 0.52), 1.35], "cielo": Color(1.0, 0.58, 0.28), "niebla": [Color(0.78, 0.42, 0.22), 0.013], "hongo": 0.26},
	"claro": {"sol": [Color(0.86, 0.88, 0.82), 0.9, 62.0, 20.0], "amb": [Color(0.74, 0.77, 0.70), 2.1], "cielo": Color(0.78, 0.79, 0.72), "niebla": [Color(0.64, 0.66, 0.60), 0.020], "hongo": 0.40},
	"manana": {"sol": [Color(1.0, 0.86, 0.62), 4.2, 26.0, -60.0], "amb": [Color(0.58, 0.64, 0.66), 1.30], "cielo": Color(0.84, 0.82, 0.68), "niebla": [Color(0.62, 0.59, 0.48), 0.015], "hongo": 0.28},
}


func luz(nombre: String) -> void:
	var l: Dictionary = LUCES[nombre]
	sol.light_color = l.sol[0]
	sol.light_energy = l.sol[1]
	sol.rotation_degrees = Vector3(-float(l.sol[2]), l.sol[3], 0)
	env.ambient_light_color = l.amb[0]
	env.ambient_light_energy = l.amb[1]
	env.background_color = l.cielo
	env.fog_light_color = l.niebla[0]
	env.fog_density = l.niebla[1]
	Contorno.material_hongo().set_shader_parameter("ganancia", l.hongo)


## Pasa de una luz a otra. t de 0 a 1.
func mezclar_luz(a: String, b: String, t: float) -> void:
	var x: Dictionary = LUCES[a]
	var y: Dictionary = LUCES[b]
	sol.light_color = x.sol[0].lerp(y.sol[0], t)
	sol.light_energy = lerpf(x.sol[1], y.sol[1], t)
	sol.rotation_degrees = Vector3(-lerpf(x.sol[2], y.sol[2], t), lerpf(x.sol[3], y.sol[3], t), 0)
	env.ambient_light_color = x.amb[0].lerp(y.amb[0], t)
	env.ambient_light_energy = lerpf(x.amb[1], y.amb[1], t)
	env.background_color = x.cielo.lerp(y.cielo, t)
	env.fog_light_color = x.niebla[0].lerp(y.niebla[0], t)
	env.fog_density = lerpf(x.niebla[1], y.niebla[1], t)
	Contorno.material_hongo().set_shader_parameter("ganancia", lerpf(x.hongo, y.hongo, t))
