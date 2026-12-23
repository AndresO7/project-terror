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
var aire: Ambiente
var reflejo: Reflejo
var carretera := {}                     ## {linea, medio, y}: franja plana de asfalto
var rng := RandomNumberGenerator.new()
var texturas := {"suelo": "suelo", "musgo": "musgo", "tierra": "tierra", "grano": "grano"}   ## las del terreno
var piso := "paso"                      ## cómo suenan los pasos donde no hay nada especial
var lejos := 140.0                      ## hasta dónde dibuja la cámara


func _init() -> void:
	ruido.seed = 1993
	ruido.frequency = 0.045
	ruido.fractal_octaves = 3
	rng.seed = 1993


func _ready() -> void:
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR      # el cielo lo pone Ambiente
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.fog_enabled = true
	env.fog_light_energy = 1.0
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	sol = DirectionalLight3D.new()
	sol.shadow_enabled = true
	sol.shadow_blur = 0.0
	sol.shadow_normal_bias = 3.0
	sol.shadow_bias = 0.05
	add_child(sol)
	_calidad()
	Opciones.cambio.connect(_calidad)
	reflejo = Reflejo.new()
	add_child(reflejo)
	aire = Ambiente.new(self)
	add_child(aire)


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
	for i in caminos.size():
		if i < _cajas.size() and not _cajas[i].has_point(Vector2(x, z)):
			continue
		var c: Array = caminos[i]
		var d := _dist_linea(c[0], Vector2(x, z))
		if d < c[1] * 2.0:
			y -= 0.05 * (1.0 - suave(c[1] * 0.5, c[1], d))
	if not carretera.is_empty():
		var d := _dist_carretera(Vector2(x, z))
		if d < carretera.medio * 2.2:
			y = lerpf(carretera.y - 0.05, y, suave(carretera.medio + 0.5, carretera.medio * 2.2, d))
	return y


## Las cajas de los caminos y de la carretera: casi todo el suelo queda lejos de ellos y no hay que medir.
var _cajas: Array[Rect2] = []
var _caja_c := Rect2()
var _xs := PackedFloat32Array()          ## las x de la carretera, si siempre avanza
func _preparar_lineas() -> void:
	_cajas.clear()
	for c in caminos:
		var r := Rect2(c[0][0], Vector2.ZERO)
		for q in c[0]:
			r = r.expand(q)
		_cajas.append(r.grow(c[1] * 2.0 + 0.1))
	_xs.clear()
	if carretera.is_empty():
		return
	_caja_c = Rect2(carretera.linea[0], Vector2.ZERO)
	for q in carretera.linea:
		_caja_c = _caja_c.expand(q)
		_xs.append(q.x)
	_caja_c = _caja_c.grow(carretera.medio * 2.2 + 0.1)
	for i in _xs.size() - 1:
		if _xs[i + 1] <= _xs[i]:
			_xs.clear()
			break


func _dist_carretera(p: Vector2) -> float:
	var l: PackedVector2Array = carretera.linea
	if _xs.is_empty():
		return _dist_linea(l, p)
	if not _caja_c.has_point(p):
		return 1e9
	var m := 1e9
	for i in range(maxi(_xs.bsearch(p.x - 7.0) - 1, 0), mini(_xs.bsearch(p.x + 7.0) + 1, l.size() - 1)):
		m = minf(m, p.distance_to(Geometry2D.get_closest_point_to_segment(p, l[i], l[i + 1])))
	return m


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


## Sobre qué se pisa, para el sonido de los pasos.
func suelo_de(x: float, z: float, y := 0.0) -> String:
	var p := Vector2(x, z)
	for q in plataformas:
		if _altura_plataforma(q, x, z) > altura(x, z) + 0.05 and y > altura(x, z) + 0.05:
			return "paso_tablas" if q.get("tablas", false) else "paso"
	if not carretera.is_empty() and _dist_linea(carretera.linea, p) < carretera.medio + 0.2:
		return "paso_asfalto"
	for g in musgos:
		if p.distance_to(g.c) < float(g.r) * 0.95:
			return "paso_musgo"
	return piso


# ------------------------------------------------------------ construir
## El suelo, en trozos de `TROZO` metros: solo se dibujan los que se ven. Las alturas se calculan en varios hilos.
const TROZO := 14.0
var _h := PackedFloat32Array()           ## las alturas de la malla ya hecha
var _hn := 0
var _hp := 0.5
var _ho := Vector2.ZERO

func terreno(tam := 84.0, paso := 0.5, centro := Vector2.ZERO) -> Node3D:
	_preparar_lineas()
	var n := int(tam / paso) + 1
	var o := centro - Vector2.ONE * tam / 2
	var filas := []
	filas.resize(n)
	var tarea := WorkerThreadPool.add_group_task(func(j: int):
		var h := PackedFloat32Array()
		var c := PackedColorArray()
		h.resize(n)
		c.resize(n)
		for i in n:
			h[i] = altura(o.x + i * paso, o.y + j * paso)
			c[i] = _color_suelo(o.x + i * paso, o.y + j * paso)
		filas[j] = [h, c], n, -1, true)
	WorkerThreadPool.wait_for_group_task_completion(tarea)
	var hs := PackedFloat32Array()
	var cs := PackedColorArray()
	for f in filas:
		hs.append_array(f[0])
		cs.append_array(f[1])
	_h = hs
	_hn = n
	_hp = paso
	_ho = o
	var mat := ShaderMaterial.new()
	mat.shader = load("res://materiales/terreno.gdshader")
	for t in texturas:
		mat.set_shader_parameter(t, Materiales.tex(texturas[t]))
	reflejo.usar(mat)
	var todo := Node3D.new()
	todo.name = "terreno"
	add_child(todo)
	var k := maxi(4, int(TROZO / paso))
	for bj in range(0, n - 1, k):
		for bi in range(0, n - 1, k):
			var mi := MeshInstance3D.new()
			mi.mesh = _trozo(bi, bj, mini(k, n - 1 - bi), mini(k, n - 1 - bj), cs)
			mi.material_override = mat
			todo.add_child(mi)
	return todo


func _trozo(bi: int, bj: int, ni: int, nj: int, cs: PackedColorArray) -> ArrayMesh:
	var w := ni + 1
	var t := w * (nj + 1)
	var vs := PackedVector3Array(); vs.resize(t)
	var ns := PackedVector3Array(); ns.resize(t)
	var co := PackedColorArray(); co.resize(t)
	var uv := PackedVector2Array(); uv.resize(t)
	var ta := PackedFloat32Array(); ta.resize(t * 4)
	var n := _hn
	var q := 0
	for j in range(bj, bj + nj + 1):
		for i in range(bi, bi + w):
			var k := j * n + i
			var x := _ho.x + i * _hp
			var z := _ho.y + j * _hp
			vs[q] = Vector3(x, _h[k], z)
			var hx := _h[k + 1 if i < n - 1 else k] - _h[k - 1 if i > 0 else k]
			var hz := _h[k + n if j < n - 1 else k] - _h[k - n if j > 0 else k]
			ns[q] = Vector3(-hx, 2.0 * _hp, -hz).normalized()
			uv[q] = Vector2(x, z)
			var g := Vector3(2.0 * _hp, hx, 0).normalized()
			ta[q * 4] = g.x; ta[q * 4 + 1] = g.y; ta[q * 4 + 2] = g.z; ta[q * 4 + 3] = -1.0
			co[q] = cs[k]
			q += 1
	var idx := PackedInt32Array()
	idx.resize(ni * nj * 6)
	q = 0
	for j in nj:
		for i in ni:
			var a := j * w + i
			for v in [a, a + 1, a + w + 1, a, a + w + 1, a + w]:
				idx[q] = v
				q += 1
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = vs
	arr[Mesh.ARRAY_NORMAL] = ns
	arr[Mesh.ARRAY_TANGENT] = ta
	arr[Mesh.ARRAY_COLOR] = co
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m


## La altura leída de la malla del suelo, sin volver a calcularla. Fuera de la malla, la función de siempre.
func sobre(x: float, z: float) -> float:
	var u := (x - _ho.x) / _hp
	var v := (z - _ho.y) / _hp
	if _hn == 0 or u < 0.0 or v < 0.0 or u >= _hn - 1 or v >= _hn - 1:
		return altura(x, z)
	var i := int(u)
	var j := int(v)
	u -= i
	v -= j
	var k := j * _hn + i
	var a := _h[k]
	var d := _h[k + _hn + 1]
	if u > v:
		var b := _h[k + 1]
		return a + u * (b - a) + v * (d - b)
	var e := _h[k + _hn]
	return a + v * (e - a) + u * (d - e)


func _color_suelo(x: float, z: float) -> Color:
	var m := 0.18 + 0.30 * ruido.get_noise_2d(x * 1.7 + 300.0, z * 1.7)
	for g in musgos:
		m = maxf(m, float(g.f) * (1.0 - suave(float(g.r) * 0.75, float(g.r) * 1.2, Vector2(x, z).distance_to(g.c))))
	var k := 0.0
	for i in caminos.size():
		if i < _cajas.size() and not _cajas[i].has_point(Vector2(x, z)):
			continue
		var c: Array = caminos[i]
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


## Cinta de asfalto sobre la franja plana de `carretera`.
func asfaltar() -> void:
	var linea: PackedVector2Array = carretera.linea
	var medio: float = carretera.medio
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lados := [-medio - 0.25, -medio * 0.5, 0.0, medio * 0.5, medio + 0.25]
	var largo := 0.0
	var n := 0
	for i in linea.size():
		var a := linea[maxi(i - 1, 0)]
		var b := linea[mini(i + 1, linea.size() - 1)]
		var d := (b - a).normalized()
		var q := Vector2(-d.y, d.x)
		if i:
			largo += linea[i].distance_to(linea[i - 1])
		for x in lados:
			var p := linea[i] + q * float(x)
			var y: float = carretera.y + 0.035 * (1.0 - pow(absf(x) / medio, 2.0))      # comba leve
			st.set_uv(Vector2(x, largo))
			st.set_normal(Vector3(q.x * x * 0.012, 1, q.y * x * 0.012).normalized())
			st.add_vertex(Vector3(p.x, y, p.y))
		n += 1
	for i in n - 1:
		for k in 4:
			var e := i * 5 + k
			for v in [e, e + 5, e + 1, e + 1, e + 5, e + 6]:
				st.add_index(v)
	var mi := MeshInstance3D.new()
	mi.name = "asfalto"
	mi.mesh = st.commit()
	var m := ShaderMaterial.new()
	m.shader = load("res://materiales/asfalto.gdshader")
	m.set_shader_parameter("asfalto", Materiales.tex("asfalto"))
	m.set_shader_parameter("grava", Materiales.tex("tierra"))
	m.set_shader_parameter("grano", Materiales.tex("grano"))
	m.set_shader_parameter("medio", medio)
	reflejo.usar(m)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


## Una línea quebrada suavizada, en puntos parejos.
static func curva(p: PackedVector2Array, paso := 2.0) -> PackedVector2Array:
	var c := Curve2D.new()
	for i in p.size():
		var t := (p[mini(i + 1, p.size() - 1)] - p[maxi(i - 1, 0)]) / 6.0
		c.add_point(p[i], -t, t)
	c.bake_interval = paso
	return c.get_baked_points()


## Radio del tronco a la altura del pecho y cuánto espacio pide cada especie.
const ESPECIES := {
	"abeto_1": [0.55, 1.0], "abeto_2": [0.42, 1.0], "abeto_3": [0.72, 1.1], "abeto_4": [0.18, 0.55],
	"pino_1": [0.25, 0.7], "pino_2": [0.31, 0.8], "seco_1": [0.32, 0.8], "seco_2": [0.44, 0.9],
	"arce_1": [0.35, 0.8], "arce_2": [0.40, 0.9], "joven_1": [0.12, 0.35], "joven_2": [0.16, 0.45],
}
const MEZCLA := ["abeto_1", "abeto_1", "abeto_1", "abeto_2", "abeto_2", "abeto_2", "abeto_3", "abeto_3", "abeto_4", "abeto_4", "pino_1", "pino_2", "pino_2", "seco_1", "seco_2", "arce_1", "arce_2", "joven_1", "joven_2", "joven_2"]


## Siembra árboles sin cuadrícula: al azar, con separación, fuera de las zonas libres.
func bosque(n: int, area: Rect2, separacion: float, libre: Callable, radio_lejos := 26.0, foco := Vector2.ZERO) -> void:
	var puestos := 0
	for intento in n * 30:
		if puestos >= n:
			break
		var x := rng.randf_range(area.position.x, area.end.x)
		var z := rng.randf_range(area.position.y, area.end.y)
		var q: String = MEZCLA[rng.randi_range(0, MEZCLA.size() - 1)]
		var e := rng.randf_range(0.82, 1.22)
		var r: float = ESPECIES[q][0] * e
		if not libre.call(x, z, r):
			continue
		var choca := false
		for a in arboles:
			if Vector2(a.x - x, a.y - z).length() < separacion * ESPECIES[q][1] + r + a.z:
				choca = true
				break
		if choca:
			continue
		var cerca := Vector2(x, z).distance_to(foco) < radio_lejos
		arbol(q, x, z, rng.randf() * TAU, e, cerca)
		puestos += 1


func arbol(q: String, x: float, z: float, giro: float, escala := 1.0, sombra := true) -> Node3D:
	var r: float = ESPECIES[q][0] * escala
	arboles.append(Vector3(x, z, r))
	obstaculos.append(Vector3(x, z, r * 1.12))
	var mi := MeshInstance3D.new()
	mi.mesh = Materiales.malla(q, "arbol")
	for i in mi.mesh.get_surface_count():
		mi.set_surface_override_material(i, Materiales.de(mi.mesh.surface_get_material(i)))
	if not sombra:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return poner(mi, x, z, giro, escala, 0.05)


## Esparce una malla pequeña por el suelo con MultiMesh.
func esparcir(malla: Mesh, mat: Material, n: int, centro: Vector2, radio: float, escala: Vector2, libre := Callable(), sombra := false, acostar := true, sube := 0.0) -> void:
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
			var no := Vector3(sobre(x - h, z) - sobre(x + h, z), 2 * h, sobre(x, z - h) - sobre(x, z + h)).normalized()
			b = Basis(Quaternion(Vector3.UP, no)) * b
			b = b * Basis.from_euler(Vector3(rng.randf_range(-0.25, 0.25), 0, rng.randf_range(-0.25, 0.25)))
		ts.append(Transform3D(b.scaled(Vector3.ONE * rng.randf_range(escala.x, escala.y)), Vector3(x, sobre(x, z) + sube, z)))
	en_celdas(malla, ts, mat, sombra, self)


## Hasta dónde se dibuja cada cosa chica. A 480 líneas, una hoja a veinticinco metros no llega a un píxel.
const HASTA := {"hoja_0": 24.0, "hoja_1": 24.0, "hoja_2": 24.0, "hoja_3": 24.0, "hojarasca": 28.0, "rama_0": 32.0, "rama_1": 32.0, "piedra_0": 40.0, "piedra_1": 40.0, "piedra_2": 40.0, "pasto": 36.0, "pasto_seco": 36.0}
const CELDA := 12.0
const ALCANCE := [0.55, 0.8, 1.0]             ## según la calidad que se elija
var _celdas: Array[MultiMeshInstance3D] = []


func _calidad() -> void:
	var c: int = Opciones.calidad
	sol.directional_shadow_max_distance = [22.0, 32.0, 42.0][c]
	sol.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL if c == 0 else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	for m in _celdas:
		m.visibility_range_end = float(m.get_meta("hasta")) * ALCANCE[c]

## Reparte copias en celdas: la tarjeta de video solo recibe las que están a la vista y cerca.
func en_celdas(malla: Mesh, ts: Array[Transform3D], mat: Material, sombra: bool, padre: Node3D) -> void:
	if ts.is_empty():
		return
	var caja := Rect2(ts[0].origin.x, ts[0].origin.z, 0, 0)
	for t in ts:
		caja = caja.expand(Vector2(t.origin.x, t.origin.z))
	var lado := maxf(CELDA, sqrt(caja.get_area() * 26.0 / ts.size()))      # donde hay pocas, celdas grandes: menos llamadas
	var celdas := {}
	for t in ts:
		celdas.get_or_add(Vector2i(((Vector2(t.origin.x, t.origin.z) - caja.position) / lado).floor()), []).append(t)
	var hasta: float = HASTA.get(malla.resource_name.trim_prefix("plantas_"), 0.0)
	for k in celdas:
		var l: Array = celdas[k]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = malla
		mm.instance_count = l.size()
		for i in l.size():
			mm.set_instance_transform(i, l[i])
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		if mat:
			mi.material_override = mat
			mi.layers = Reflejo.CAPA_FUERA
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if sombra else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if hasta > 0.0:
			mi.set_meta("hasta", hasta)
			mi.visibility_range_end = hasta * ALCANCE[Opciones.calidad]
			_celdas.append(mi)
		padre.add_child(mi)


## Sotobosque completo alrededor de un punto. En manchas, no parejo: cada planta busca su ruido.
func sotobosque(centro: Vector2, radio: float, libre: Callable, densidad := 1.0) -> void:
	var area := PI * radio * radio * densidad
	var manchas := func(corre: float, corte: float, tam: float) -> Callable:
		return func(x: float, z: float, r: float) -> bool:
			return ruido.get_noise_2d(x * tam + corre, z * tam - corre) > corte and libre.call(x, z, maxf(r, 0.5))
	esparcir(Materiales.malla("plantas", "hojarasca"), Materiales.crear("hojarasca"), int(area * 0.42), centro, radio, Vector2(0.55, 1.25), libre, false, true, 0.0)
	for i in 4:
		esparcir(Materiales.malla("plantas", "hoja_%d" % i), Materiales.crear("hojas"), int(area * 0.42), centro, radio, Vector2(0.75, 1.3), libre, true, true, 0.012)
	esparcir(Materiales.malla("plantas", "pasto"), Materiales.crear("pasto"), int(area * 1.05), centro, radio * 1.15, Vector2(0.55, 1.25), manchas.call(40.0, 0.05, 5.0), false, false)
	esparcir(Materiales.malla("plantas", "pasto_seco"), Materiales.crear("pasto_seco"), int(area * 0.42), centro, radio * 1.2, Vector2(0.5, 1.1), manchas.call(190.0, 0.12, 4.0), false, false)
	esparcir(Materiales.malla("plantas", "helecho"), Materiales.crear("helecho"), int(area * 0.16), centro, radio * 1.3, Vector2(0.65, 1.30), manchas.call(410.0, 0.0, 3.0), false, false)
	esparcir(Materiales.malla("plantas", "helecho_b"), Materiales.crear("helecho"), int(area * 0.14), centro, radio * 1.2, Vector2(0.6, 1.15), manchas.call(410.0, -0.12, 3.0), false, false)
	var alto := func(x: float, z: float, _r: float) -> bool:      # lo que estorba la vista, lejos de lo que se mira
		return ruido.get_noise_2d(x * 3.0 + 700.0, z * 3.0) > 0.08 and libre.call(x, z, 1.1)
	esparcir(Materiales.malla("plantas", "arandano"), Materiales.crear("arandano"), int(area * 0.09), centro, radio * 1.45, Vector2(0.7, 1.25), alto, true, false)
	esparcir(Materiales.malla("plantas", "arandano_b"), Materiales.crear("arandano"), int(area * 0.10), centro, radio * 1.3, Vector2(0.7, 1.2), alto, true, false)
	for i in 3:
		esparcir(Materiales.malla("plantas", "piedra_%d" % i), Materiales.crear("piedra"), int(area * 0.012), centro, radio * 1.2, Vector2(0.5, 1.1), libre, true, true, -0.04)
	for i in 2:
		esparcir(Materiales.malla("plantas", "rama_%d" % i), Materiales.crear("corteza_seca"), int(area * 0.022), centro, radio * 1.2, Vector2(0.6, 1.1), libre, true, true, 0.0)


# ------------------------------------------------------------ luz
const LUCES := {
	# sol(color, energía, altura, rumbo), ambiente(color, energía), niebla(color, densidad).
	# cielo: arriba; bajo: horizonte. mojado, bruma, polvo, estrellas y nublado van de 0 a 1.
	"tarde": {"sol": [Color(1.0, 0.72, 0.42), 5.2, 17.0, -128.0], "amb": [Color(0.64, 0.61, 0.54), 1.65], "cielo": Color(0.46, 0.50, 0.50), "bajo": Color(1.0, 0.76, 0.45), "nube": Color(1.0, 0.74, 0.48), "halo": Color(1.0, 0.62, 0.28), "nublado": 0.75, "niebla": [Color(0.86, 0.62, 0.36), 0.013], "bruma": 0.30, "polvo": 1.0, "mojado": 0.0, "estrellas": 0.0, "hongo": 0.24},
	"anochecer": {"sol": [Color(0.55, 0.50, 0.62), 0.45, 9.0, 80.0], "amb": [Color(0.34, 0.40, 0.56), 0.42], "cielo": Color(0.10, 0.13, 0.24), "bajo": Color(0.46, 0.30, 0.30), "nube": Color(0.26, 0.22, 0.31), "halo": Color(0.42, 0.18, 0.12), "nublado": 0.80, "niebla": [Color(0.13, 0.14, 0.21), 0.022], "bruma": 0.35, "polvo": 0.0, "mojado": 0.85, "estrellas": 0.25, "hongo": 0.80},
	"lluvia": {"sol": [Color(0.45, 0.55, 0.75), 0.42, 55.0, 30.0], "amb": [Color(0.28, 0.36, 0.50), 0.40], "cielo": Color(0.050, 0.066, 0.105), "bajo": Color(0.085, 0.110, 0.165), "nube": Color(0.085, 0.105, 0.150), "halo": Color(0, 0, 0), "nublado": 1.0, "niebla": [Color(0.04, 0.052, 0.078), 0.028], "bruma": 0.35, "polvo": 0.0, "mojado": 1.0, "estrellas": 0.0, "hongo": 1.00},
	"amanecer": {"sol": [Color(0.80, 0.82, 0.90), 1.9, 16.0, -50.0], "amb": [Color(0.52, 0.60, 0.70), 1.30], "cielo": Color(0.50, 0.58, 0.68), "bajo": Color(0.82, 0.76, 0.70), "nube": Color(0.72, 0.72, 0.74), "halo": Color(0.42, 0.32, 0.22), "nublado": 0.85, "niebla": [Color(0.46, 0.52, 0.57), 0.026], "bruma": 0.85, "polvo": 0.0, "mojado": 0.8, "estrellas": 0.0, "hongo": 0.45},
	"tarde_gris": {"sol": [Color(1.0, 0.88, 0.68), 2.6, 34.0, 40.0], "amb": [Color(0.62, 0.63, 0.58), 1.40], "cielo": Color(0.52, 0.54, 0.52), "bajo": Color(0.84, 0.78, 0.64), "nube": Color(0.80, 0.76, 0.66), "halo": Color(0.30, 0.24, 0.14), "nublado": 1.0, "niebla": [Color(0.58, 0.56, 0.47), 0.016], "bruma": 0.40, "polvo": 0.35, "mojado": 0.55, "estrellas": 0.0, "hongo": 0.36},
	"noche": {"sol": [Color(0.50, 0.62, 0.86), 0.62, 48.0, -35.0], "amb": [Color(0.24, 0.32, 0.48), 0.30], "cielo": Color(0.010, 0.015, 0.034), "bajo": Color(0.034, 0.044, 0.078), "nube": Color(0.034, 0.042, 0.070), "halo": Color(0.02, 0.026, 0.04), "nublado": 0.55, "niebla": [Color(0.014, 0.018, 0.032), 0.030], "bruma": 0.30, "polvo": 0.0, "mojado": 0.7, "estrellas": 1.0, "hongo": 1.00},
	"atardecer": {"sol": [Color(1.0, 0.60, 0.33), 4.3, 15.0, 28.0], "amb": [Color(0.70, 0.56, 0.52), 1.35], "cielo": Color(0.40, 0.36, 0.44), "bajo": Color(1.0, 0.56, 0.28), "nube": Color(0.95, 0.50, 0.32), "halo": Color(1.0, 0.45, 0.18), "nublado": 0.85, "niebla": [Color(0.78, 0.42, 0.22), 0.013], "bruma": 0.35, "polvo": 0.8, "mojado": 0.45, "estrellas": 0.0, "hongo": 0.26},
	# la segunda parte
	"mediodia": {"sol": [Color(1.0, 0.93, 0.80), 5.0, 58.0, -30.0], "amb": [Color(0.66, 0.67, 0.64), 1.55], "cielo": Color(0.36, 0.48, 0.58), "bajo": Color(0.84, 0.82, 0.72), "nube": Color(0.92, 0.88, 0.78), "halo": Color(0.40, 0.34, 0.22), "nublado": 0.55, "niebla": [Color(0.66, 0.65, 0.58), 0.0042], "bruma": 0.10, "polvo": 1.0, "mojado": 0.0, "estrellas": 0.0, "hongo": 0.27},
	"ocaso": {"sol": [Color(1.0, 0.46, 0.22), 2.3, 6.0, 72.0], "amb": [Color(0.50, 0.42, 0.50), 0.95], "cielo": Color(0.17, 0.18, 0.30), "bajo": Color(0.92, 0.42, 0.22), "nube": Color(0.66, 0.32, 0.28), "halo": Color(0.90, 0.32, 0.12), "nublado": 0.75, "niebla": [Color(0.42, 0.26, 0.23), 0.0075], "bruma": 0.30, "polvo": 0.4, "mojado": 0.0, "estrellas": 0.15, "hongo": 0.42},
	"once_y_diez": {"sol": [Color(1.0, 0.90, 0.68), 5.4, 44.0, 128.0], "amb": [Color(0.62, 0.66, 0.60), 1.45], "cielo": Color(0.40, 0.55, 0.66), "bajo": Color(0.88, 0.86, 0.72), "nube": Color(0.95, 0.90, 0.78), "halo": Color(0.46, 0.38, 0.22), "nublado": 0.55, "niebla": [Color(0.66, 0.67, 0.56), 0.010], "bruma": 0.25, "polvo": 1.0, "mojado": 0.25, "estrellas": 0.0, "hongo": 0.26},
	"dia_enorme": {"sol": [Color(1.0, 0.95, 0.82), 5.2, 56.0, 62.0], "amb": [Color(0.70, 0.74, 0.74), 1.60], "cielo": Color(0.27, 0.46, 0.66), "bajo": Color(0.80, 0.84, 0.80), "nube": Color(0.95, 0.92, 0.84), "halo": Color(0.42, 0.36, 0.22), "nublado": 0.45, "niebla": [Color(0.66, 0.72, 0.72), 0.0050], "bruma": 0.0, "polvo": 0.5, "mojado": 0.1, "estrellas": 0.0, "hongo": 0.27},
	"cresta": {"sol": [Color(1.0, 0.93, 0.78), 4.4, 33.0, -118.0], "amb": [Color(0.62, 0.70, 0.76), 1.45], "cielo": Color(0.22, 0.42, 0.66), "bajo": Color(0.74, 0.80, 0.80), "nube": Color(0.92, 0.90, 0.84), "halo": Color(0.46, 0.38, 0.22), "nublado": 0.80, "niebla": [Color(0.60, 0.68, 0.72), 0.00030], "bruma": 0.0, "polvo": 0.0, "mojado": 0.0, "estrellas": 0.0, "hongo": 0.27},
	"ciega": {"sol": [Color(0.40, 0.46, 0.60), 0.02, 60.0, 0.0], "amb": [Color(0.30, 0.34, 0.42), 0.014], "cielo": Color(0.002, 0.0025, 0.004), "bajo": Color(0.003, 0.0035, 0.005), "nube": Color(0.003, 0.0035, 0.005), "halo": Color(0, 0, 0), "nublado": 1.0, "niebla": [Color(0.002, 0.0025, 0.004), 0.06], "bruma": 0.0, "polvo": 0.0, "mojado": 0.3, "estrellas": 0.0, "hongo": 1.0},
	"claro": {"sol": [Color(0.86, 0.88, 0.82), 0.9, 62.0, 20.0], "amb": [Color(0.74, 0.77, 0.70), 2.1], "cielo": Color(0.62, 0.66, 0.64), "bajo": Color(0.84, 0.84, 0.76), "nube": Color(0.82, 0.82, 0.76), "halo": Color(0.10, 0.10, 0.08), "nublado": 1.0, "niebla": [Color(0.64, 0.66, 0.60), 0.020], "bruma": 0.70, "polvo": 0.0, "mojado": 0.6, "estrellas": 0.0, "hongo": 0.40},
	"manana": {"sol": [Color(1.0, 0.86, 0.62), 4.2, 26.0, -60.0], "amb": [Color(0.58, 0.64, 0.66), 1.30], "cielo": Color(0.46, 0.58, 0.66), "bajo": Color(0.92, 0.84, 0.66), "nube": Color(0.95, 0.86, 0.70), "halo": Color(0.70, 0.52, 0.28), "nublado": 0.7, "niebla": [Color(0.62, 0.59, 0.48), 0.015], "bruma": 0.60, "polvo": 0.7, "mojado": 0.6, "estrellas": 0.0, "hongo": 0.28},
}


func luz(nombre: String) -> void:
	_aplicar(LUCES[nombre])


## Pasa de una luz a otra. t de 0 a 1.
func mezclar_luz(a: String, b: String, t: float) -> void:
	_aplicar(_mezcla(LUCES[a], LUCES[b], t))


## Deja el aire como siempre: nada respira, nada se inclina y el agua va a la misma hora que el cielo.
func calmar() -> void:
	aire.respira = 0.0
	aire.tumba = 0.0
	aire.agua_a_otra_hora("")


func _luces_de_noche(_n: float) -> void:
	pass


static func _mezcla(a: Variant, b: Variant, t: float) -> Variant:
	if a is Dictionary:
		var d := {}
		for k in a:
			d[k] = _mezcla(a[k], b[k], t)
		return d
	if a is Array:
		var l := []
		for i in a.size():
			l.append(_mezcla(a[i], b[i], t))
		return l
	return lerp(a, b, t)


func _aplicar(l: Dictionary) -> void:
	sol.light_color = l.sol[0]
	sol.light_energy = l.sol[1]
	sol.rotation_degrees = Vector3(-float(l.sol[2]), l.sol[3], 0)
	env.ambient_light_color = l.amb[0]
	env.ambient_light_energy = l.amb[1]
	env.background_color = l.niebla[0]
	env.fog_light_color = l.niebla[0]
	env.fog_density = l.niebla[1]
	aire.poner(l, sol.basis.z)
	_luces_de_noche(l.hongo)
	RenderingServer.global_shader_parameter_set("mojado", l.mojado)
	Contorno.ganancia(l.hongo)
