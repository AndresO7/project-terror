class_name Contorno
extends Node3D
## El sistema que define el juego: donde alguien durmió, al levantarse, brota su forma.
## Lee datos/posturas/<nombre>.json: hunde la tierra donde estuvo el cuerpo y planta racimos en el borde.

signal broto

const ALTURA := 0.075
static var _formas := {}
static var _mallas: Array[Mesh] = []
static var _material: ShaderMaterial

var suelo := Callable()          ## (x, z) global -> altura del terreno
var puntos: Array[Dictionary] = []   ## pos, giro, tam, variante, cortado, crece 0..1
var largo := 1.0
var brotando := false
var _mm: Array[MultiMeshInstance3D] = []
var _pies: MultiMeshInstance3D
var _t := 0.0
var _dur := 1.0
var _sonido_en := 0


func _init() -> void:
	add_to_group("contorno")


static func forma(postura: String) -> Dictionary:
	if not _formas.has(postura):
		var txt := FileAccess.get_file_as_string("res://datos/posturas/%s.json" % postura)
		_formas[postura] = JSON.parse_string(txt)
	return _formas[postura]


static func material_hongo() -> ShaderMaterial:
	if _material == null:
		_material = ShaderMaterial.new()
		_material.shader = load("res://materiales/hongo.gdshader")
	return _material


## Los hongos comunes: el mismo material, pero crema y teñido por la luz. El blanco es solo de los otros.
static var _comun: ShaderMaterial
static func material_comun() -> ShaderMaterial:
	if _comun == null:
		_comun = ShaderMaterial.new()
		_comun.shader = load("res://materiales/hongo.gdshader")
		_comun.set_shader_parameter("pureza", 1.0)
		_comun.set_shader_parameter("tinte", Color(0.93, 0.87, 0.78))
		_comun.set_shader_parameter("brillo_minimo", 0.0)
		_comun.set_shader_parameter("tope", 0.80)
	return _comun


static func ganancia(v: float) -> void:
	material_hongo().set_shader_parameter("ganancia", v)
	material_comun().set_shader_parameter("ganancia", v)


static var _de_noche := -1.0
## Con el visor puesto brillan solos: es lo que más se ve.
static func de_noche(v: float) -> void:
	if v == _de_noche:
		return
	_de_noche = v
	material_hongo().set_shader_parameter("brillo_minimo", lerpf(0.055, 0.80, v))
	material_comun().set_shader_parameter("brillo_minimo", lerpf(0.0, 0.45, v))


static func parpado(v: float) -> void:
	material_hongo().set_shader_parameter("parpado", v)
	material_comun().set_shader_parameter("parpado", v)


static func mallas() -> Array[Mesh]:
	if _mallas.is_empty():
		var esc: Node = (load("res://modelos/hongo_blanco.glb") as PackedScene).instantiate()
		for m in esc.find_children("*", "MeshInstance3D", true, false):
			_mallas.append((m as MeshInstance3D).mesh)
		esc.free()
	return _mallas


## Planta el contorno ya crecido.
func mostrar(postura: String, escala := 1.0, semilla := 7) -> void:
	_plantar(postura, escala, semilla)
	for p in puntos:
		p.crece = 1.0
	_actualizar()


## Función única del diseño: los hongos salen en orden, siguiendo el recorrido.
func brotar(postura: String, escala := 1.0, duracion := 4.0, semilla := 7) -> void:
	_plantar(postura, escala, semilla)
	_t = 0.0
	_dur = maxf(duracion, 0.05)
	if _mat_hueco:
		_mat_hueco.set_shader_parameter("fuerza", 0.0)
	_sonido_en = 0
	brotando = true
	_actualizar()


## Cuánto se aparta el contorno del cuerpo, en metros. Con alguien adentro hace falta un poco.
var holgura := 0.0


func _plantar(postura: String, escala: float, semilla: int) -> void:
	var f := forma(postura)
	_racimos = true
	if f.has("partes"):          # varias manchas sueltas: dos rodillas y una mano
		var todos: Array[Dictionary] = []
		var desde := 0
		for h in f.partes:
			_sembrar((f.puntos as Array).slice(desde, int(h)), (f.tam as Array).slice(desde, int(h)), escala, semilla + int(h), false)
			todos.append_array(puntos)
			desde = int(h)
		puntos = todos
		_crear_multimallas()
	else:
		_sembrar(f.puntos, f.tam, escala, semilla)
	_racimos = false
	_hundir(postura, f, escala)


# ------------------------------------------------------------ el hueco
## Donde estuvo el cuerpo la tierra quedó hundida, oscura y húmeda. Es lo primero que se ve: un hueco con forma de alguien.
var _hueco: MeshInstance3D
var _mat_hueco: ShaderMaterial
var hueco := 1.0                 ## cuánto se nota

func _hundir(postura: String, f: Dictionary, escala: float) -> void:
	if _hueco:
		_hueco.queue_free()
		_hueco = null
	var ruta := "res://materiales/texturas/huella_%s.png" % postura
	if not f.has("caja") or not ResourceLoader.exists(ruta):
		return
	var c: Array = f.caja      # x0, z0, x1, z1
	var nx := 14
	var nz := 28
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in nz + 1:
		for i in nx + 1:
			var u := Vector2(float(i) / nx, float(k) / nz)
			var p := Vector3(lerpf(c[0], c[2], u.x) * escala, 0, lerpf(c[1], c[3], u.y) * escala)
			p.y = _altura(p) + 0.007
			st.set_uv(u)
			st.set_normal(Vector3.UP)
			st.add_vertex(p)
	for k in nz:
		for i in nx:
			var a := k * (nx + 1) + i
			for q in [a, a + 1, a + nx + 1, a + 1, a + nx + 2, a + nx + 1]:
				st.add_index(q)
	_mat_hueco = ShaderMaterial.new()
	_mat_hueco.shader = load("res://materiales/huella.gdshader")
	_mat_hueco.render_priority = -90        # después del filtro de pantalla, antes que los hongos
	_mat_hueco.set_shader_parameter("forma", load(ruta))
	_mat_hueco.set_shader_parameter("grano", Materiales.tex("grano"))
	_mat_hueco.set_shader_parameter("fuerza", hueco)
	_hueco = MeshInstance3D.new()
	_hueco.mesh = st.commit()
	_hueco.material_override = _mat_hueco
	_hueco.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_hueco)


## Una línea cualquiera, sin cerrar: la uña de la ladera, la fila del bosque. Los puntos van en metros, alrededor del nodo.
func trazar(pts: PackedVector2Array, tam := 1.0, semilla := 7, hileras := 1, separacion := 0.09) -> void:
	puntos.clear()
	var todos: Array[Dictionary] = []
	for h in hileras:
		var l := []
		var t := []
		for i in pts.size():
			var d := (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
			var q := pts[i] + Vector2(-d.y, d.x) * (h - (hileras - 1) / 2.0) * separacion
			l.append([q.x, q.y])
			t.append(tam * (1.0 - 0.22 * absf(h - (hileras - 1) / 2.0)))
		_abierta = true
		_sembrar(l, t, 1.0, semilla + h * 31, false)
		todos.append_array(puntos)
	puntos = todos
	_abierta = false
	for p in puntos:
		p.crece = 1.0
	_crear_multimallas()
	_actualizar()


var _abierta := false
var _racimos := false            ## salen de a varios, apretados y desparejos, no como cuentas de collar

func _sembrar(pts: Array, tam: Array, escala: float, semilla: int, crear := true) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = semilla
	puntos.clear()
	largo = 0.0
	var falta := 0.0
	var n := pts.size()
	var area := 0.0      # el signo dice en qué sentido va el polígono: de ahí sale hacia dónde es «afuera»
	for i in n:
		area += float(pts[i][0]) * float(pts[(i + 1) % n][1]) - float(pts[(i + 1) % n][0]) * float(pts[i][1])
	for i in n:
		var a := Vector2(pts[i][0], pts[i][1]) * escala
		var b := Vector2(pts[(i + 1) % n][0], pts[(i + 1) % n][1]) * escala
		if _abierta and i == n - 1:
			break
		var paso := a.distance_to(b)
		falta -= paso
		largo += paso
		if falta > 0.0:
			continue
		var t := float(tam[i])
		falta = rng.randf_range(0.056, 0.078) * t
		var i0 := maxi(i - 3, 0) if _abierta else (i - 3 + n) % n
		var i1 := mini(i + 3, n - 1) if _abierta else (i + 3) % n
		var c0 := Vector2(pts[i0][0], pts[i0][1]) * escala
		var c1 := Vector2(pts[i1][0], pts[i1][1]) * escala
		var tan_ := (c1 - c0).normalized()
		var normal := Vector2(tan_.y, -tan_.x) * signf(area)
		var p := a + normal * rng.randf_range(0.0, 0.012) * t
		p += normal * holgura * smoothstep(0.55, 0.95, t)      # las manos no se despegan: ahí está el dibujo
		puntos.append({
			"pos": Vector3(p.x, 0.0, p.y), "giro": rng.randf_range(0.0, TAU),
			"inclina": Vector2(rng.randf_range(-0.16, 0.16), rng.randf_range(-0.16, 0.16)),
			"tam": t * rng.randf_range(0.84, 1.18), "variante": rng.randi_range(0, 2),
			"cortado": false, "crece": 0.0, "en": largo})
		if _racimos:
			var ult: Dictionary = puntos[-1]
			var mano := t < 0.62            # en la mano van de a uno: ahí está el dibujo
			var gordo := rng.randf()
			ult.tam = t * (rng.randf_range(0.80, 1.05) if mano else lerpf(0.50, 1.35, gordo * gordo))
			ult.inclina = Vector2(normal.y, -normal.x) * rng.randf_range(0.05, 0.40) + Vector2(rng.randf_range(-0.14, 0.14), rng.randf_range(-0.14, 0.14))
			if not mano:
				for h in [0, 1, 1, 2, 2, 3, 4][rng.randi_range(0, 6)]:      # los chicos, pegados al grande y hacia afuera
					var s2 := rng.randf_range(0.24, 0.70) * t
					var r2 := 0.020 + 0.030 * rng.randf()
					var q := p + normal * (r2 * rng.randf_range(0.0, 1.3)) + tan_ * rng.randf_range(-0.045, 0.045)
					puntos.append({"pos": Vector3(q.x, 0.0, q.y), "giro": rng.randf_range(0.0, TAU),
						"inclina": Vector2(normal.y, -normal.x) * rng.randf_range(0.1, 0.55) + Vector2(rng.randf_range(-0.2, 0.2), rng.randf_range(-0.2, 0.2)),
						"tam": s2, "variante": rng.randi_range(0, 2), "cortado": false, "crece": 0.0, "en": largo})
	for p in puntos:
		p.en = p.en / largo
		if _racimos:              # brotan por todas partes, como piel de gallina, no como quien dibuja
			p.en = 0.25 * float(p.en) + 0.75 * rng.randf()
	if crear:
		_crear_multimallas()


func _crear_multimallas() -> void:
	for m in _mm:
		m.queue_free()
	_mm.clear()
	var ms := mallas()
	var idx := [0, 0, 0]
	for p in puntos:
		p["i"] = idx[p.variante]
		idx[p.variante] += 1
	for k in 3:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = ms[k]
		mm.instance_count = idx[k]
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = material_hongo()
		add_child(mi)
		_mm.append(mi)


func _altura(p: Vector3) -> float:
	if not suelo.is_valid():
		return 0.0
	var g := global_transform * p
	return float(suelo.call(g.x, g.z)) - global_position.y


func transformar(p: Dictionary) -> Transform3D:
	var c: float = p.crece
	var pos: Vector3 = p.pos
	pos.y = _altura(pos)
	var s: float = maxf(0.001, float(p.tam) * minf(c * 1.4, 1.0))
	if c > 0.0 and c < 1.0:
		s *= 1.0 + 0.12 * sin(c * PI)
	pos.y -= (1.0 - minf(c * 1.15, 1.0)) * ALTURA * float(p.tam) + 0.004
	var b := Basis.from_euler(Vector3(p.inclina.x, p.giro, p.inclina.y)).scaled(Vector3.ONE * s)
	if p.cortado or c <= 0.0:
		b = Basis.from_scale(Vector3.ONE * 0.0001)
		pos.y -= 0.3
	return Transform3D(b, pos)


func _actualizar() -> void:
	for p in puntos:
		_mm[p.variante].multimesh.set_instance_transform(p.i, transformar(p))


func _process(dt: float) -> void:
	if not brotando:
		return
	_t += dt
	var listo := true
	var nacidos := 0
	for p in puntos:
		p.crece = clampf((_t - float(p.en) * (_dur - 0.55 if _dur > 1.2 else _dur)) / 0.55, 0.0, 1.0)
		if p.crece > 0.0:
			nacidos += 1
		if p.crece < 1.0:
			listo = false
	if nacidos > _sonido_en:
		_sonido_en = nacidos
		if has_node("/root/Sonido"):
			get_node("/root/Sonido").brote(global_position)
	_actualizar()
	if _mat_hueco:
		_mat_hueco.set_shader_parameter("fuerza", hueco * smoothstep(0.0, 0.7, _t / _dur))
	if listo:
		brotando = false
		broto.emit()


## Corta los hongos a menos de «radio» del punto global. Deja el pie blanco en la tierra.
func cortar_cerca(punto: Vector3, radio := 0.22) -> int:
	var n := 0
	var local := to_local(punto)
	for p in puntos:
		if not p.cortado and p.crece >= 1.0 and Vector2(p.pos.x - local.x, p.pos.z - local.z).length() < radio:
			p.cortado = true
			n += 1
	if n > 0:
		_actualizar()
		_plantar_pies()
	return n


## Corta uno solo, el más cercano al punto. Para cosechar caminando.
func cortar_uno(punto: Vector3, radio: float) -> bool:
	var local := to_local(punto)
	var mejor: Variant = null
	var m := radio
	for p in puntos:
		if p.cortado or p.crece < 1.0:
			continue
		var d := Vector2(p.pos.x - local.x, p.pos.z - local.z).length()
		if d < m:
			m = d
			mejor = p
	if mejor == null:
		return false
	mejor.cortado = true
	_mm[mejor.variante].multimesh.set_instance_transform(mejor.i, transformar(mejor))
	_plantar_pies()
	return true


func cortar_todo() -> int:
	return cortar_cerca(global_position, 1000.0)


## ¿Hay algún hongo de pie? Los pies cortados no cuentan.
func hay_de_pie() -> bool:
	return is_visible_in_tree() and puntos.any(func(p): return p.crece > 0.0 and not p.cortado)


func quedan() -> int:
	return puntos.filter(func(p): return not p.cortado).size()


## Los pies cortados: botones blancos al ras de la tierra. Siguen dibujando la forma.
func _plantar_pies() -> void:
	if _pies == null:
		var c := CylinderMesh.new()
		c.top_radius = 0.0145
		c.bottom_radius = 0.017
		c.height = 0.022
		c.radial_segments = 10
		c.rings = 1
		_pies = MultiMeshInstance3D.new()
		_pies.multimesh = MultiMesh.new()
		_pies.multimesh.transform_format = MultiMesh.TRANSFORM_3D
		_pies.multimesh.mesh = c
		_pies.material_override = material_hongo()
		add_child(_pies)
	# los chicos se van enteros con la navaja; de los grandes queda el pie, cada uno a su altura
	var cortados := puntos.filter(func(p): return p.cortado and (p.tam > 0.42 or not _racimos))
	_pies.multimesh.instance_count = cortados.size()
	for i in cortados.size():
		var p: Dictionary = cortados[i]
		var pos: Vector3 = p.pos
		pos.y = _altura(pos) + 0.008
		var s := 0.75 + 0.75 * float(p.tam) if not _racimos else 0.30 + 1.15 * float(p.tam)
		var h := 1.0 if not _racimos else 0.5 + 1.9 * fposmod(float(p.giro) * 7.31, 1.0)
		_pies.multimesh.set_instance_transform(i, Transform3D(
			Basis.from_euler(Vector3(p.inclina.x * 0.7, p.giro, p.inclina.y * 0.7)).scaled(Vector3(s, h, s)), pos))
