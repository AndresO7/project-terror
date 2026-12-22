extends Mundo
## El sendero que no termina: un pedazo de bosque de P por P metros que se repite para todos lados.
## Quien camina no se mueve de verdad de sitio: el pedazo entero salta con sus pies. Caminar derecho
## o salirse a un costado lleva otra vez a la misma fila, al mismo tocón.

const P := 34.0
const TOCON := Vector2(1.9, -3.0)
const PIEDRAS := Vector2(9.6, 8.6)       ## por donde se sube a la cresta
var mosaico: Node3D                      ## todo lo que se repite
var marcas: Node3D                       ## lo que hay una sola vez por vuelta: el tocón, las piedras
var casilla := Vector2i.ZERO             ## en qué copia está quien camina
var fila: Contorno
var tocon: Node3D
var piedras: Node3D
var _base: Array[Vector3] = []
var _base_plat: Array[Dictionary] = []
var tazas: Array[Node3D] = []


## Por dónde va la fila, según z. Se repite cada P.
static func eje(z: float) -> float:
	var a := z / P * TAU
	return 1.9 * sin(a) + 0.7 * sin(2.0 * a + 1.1)


func altura(x: float, z: float) -> float:
	var a := x / P * TAU
	var b := z / P * TAU
	var y := 0.22 * sin(a + 0.6) * cos(b) + 0.16 * sin(2.0 * a - b + 1.0) + 0.10 * cos(3.0 * b + a) + 0.05 * sin(5.0 * a + 2.0) * sin(4.0 * b)
	var qx := fposmod(x + P / 2, P) - P / 2
	var qz := fposmod(z + P / 2, P) - P / 2
	# el sendero va apenas hundido y al costado el suelo sube
	var d := absf(qx - eje(qz))
	y -= 0.10 * (1.0 - suave(0.4, 1.3, d))
	y += 1.15 * (1.0 - suave(0.4, 3.2, Vector2(qx, qz).distance_to(PIEDRAS)))
	return y


func _color_suelo(x: float, z: float) -> Color:
	var a := x / P * TAU
	var b := z / P * TAU
	var qx := fposmod(x + P / 2, P) - P / 2
	var qz := fposmod(z + P / 2, P) - P / 2
	var m := 0.26 + 0.20 * sin(3.0 * a + 1.0) * sin(2.0 * b) + 0.14 * cos(5.0 * b - 2.0 * a)
	var k := 1.0 - suave(0.35, 0.95, absf(qx - eje(qz)))
	return Color(clampf(m, 0, 1), k * 0.8, 0.0)


func armar() -> void:
	limites = Rect2(-1e6, -1e6, 2e6, 2e6)
	mosaico = Node3D.new()
	add_child(mosaico)
	var t := terreno(P * 2.0 + 24.0, 0.5, Vector2.ZERO)
	t.reparent(mosaico)
	# un pedazo de bosque; las copias se dibujan alrededor
	var linea := PackedVector2Array()
	for i in 35:
		linea.append(Vector2(eje(-P / 2 + i * P / 34.0), -P / 2 + i * P / 34.0))
	var arb := []
	for intento in 3000:
		if arb.size() >= 62:
			break
		var q := Vector2(rng.randf_range(-P / 2, P / 2), rng.randf_range(-P / 2, P / 2))
		var e: String = MEZCLA[rng.randi_range(0, MEZCLA.size() - 1)]
		var s := rng.randf_range(0.82, 1.2)
		var r: float = ESPECIES[e][0] * s
		if _dist_linea(linea, q) < 1.5 + r or q.distance_to(TOCON) < 1.6 + r or q.distance_to(PIEDRAS) < 2.6 + r:
			continue
		var al_paso := Geometry2D.get_closest_point_to_segment(q, PIEDRAS, Vector2(eje(6.0), 6.0)).distance_to(q)
		if al_paso < 1.7 + r or e.begins_with("arce") and (al_paso < 5.0 or q.distance_to(TOCON) < 5.0 or _dist_linea(linea, q) < 3.4):
			continue
		var choca := false
		for a in arb:
			var d := Vector2(absf(a[1].x - q.x), absf(a[1].y - q.y))
			d = Vector2(minf(d.x, P - d.x), minf(d.y, P - d.y))
			if d.length() < 2.5 * ESPECIES[e][1] + r + a[3]:
				choca = true
				break
		if not choca:
			arb.append([e, q, rng.randf() * TAU, r, s])
			_base.append(Vector3(q.x, q.y, r * 1.12))
	for e in ESPECIES:
		var ts: Array[Transform3D] = []
		for a in arb:
			if a[0] == e:
				_copiar(ts, Basis(Vector3.UP, a[2]).scaled(Vector3.ONE * a[4]), a[1], -0.05, 24.0)
		if ts.is_empty():
			continue
		var malla := Materiales.malla(e, "arbol")
		_multi(malla, ts, true)
	# plantas: también se repiten
	for d in [["pasto", "pasto", 520, 0.6, 1.2], ["helecho", "helecho", 130, 0.6, 1.25], ["helecho_b", "helecho", 120, 0.6, 1.1], ["pasto_seco", "pasto_seco", 170, 0.5, 1.0], ["arandano", "arandano", 26, 0.7, 1.2],
			["hojarasca", "hojarasca", 190, 0.6, 1.2], ["hoja_0", "hojas", 260, 0.8, 1.3], ["hoja_1", "hojas", 260, 0.8, 1.3], ["hoja_2", "hojas", 260, 0.8, 1.3], ["rama_0", "corteza_seca", 14, 0.7, 1.1], ["rama_1", "corteza_seca", 10, 0.7, 1.1], ["piedra_0", "piedra", 16, 0.5, 1.2], ["piedra_1", "piedra", 18, 0.5, 1.2]]:
		var ts: Array[Transform3D] = []
		var alta: bool = d[0] in ["arandano", "helecho", "helecho_b"]
		for i in d[2]:
			var q := Vector2(rng.randf_range(-P / 2, P / 2), rng.randf_range(-P / 2, P / 2))
			var f := _dist_linea(linea, q)
			if f < (0.9 if alta else 0.45) or q.distance_to(TOCON) < (0.9 if alta else 0.35) or q.distance_to(PIEDRAS) < 1.7:
				continue
			var b := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(d[3], d[4]))
			_copiar(ts, b, q, 0.012 if d[1] in ["hojas", "hojarasca"] else 0.0, 16.0)
		_multi(Materiales.malla("plantas", d[0]), ts, false, Materiales.crear(d[1]))
	# la fila: sigue y sigue
	fila = Contorno.new()
	fila.suelo = altura
	mosaico.add_child(fila)
	var pts := PackedVector2Array()
	var z := -P / 2 - 17.0
	while z < P / 2 + 17.0:
		pts.append(Vector2(eje(z) - 0.62, z))
		z += 0.045
	fila.trazar(pts, 1.25, 3)
	# lo que se reconoce
	marcas = Node3D.new()
	add_child(marcas)
	tocon = Materiales.pieza("plantas", "tocon")
	marcas.add_child(tocon)
	tocon.scale = Vector3.ONE * 1.25
	tocon.position = Vector3(TOCON.x, altura(TOCON.x, TOCON.y), TOCON.y)
	_base.append(Vector3(TOCON.x, TOCON.y, 0.34))
	piedras = Node3D.new()
	marcas.add_child(piedras)
	for r in [["risco_3", 2.4, -1.5, 0.75, 0.4], ["risco_1", -1.6, 1.9, 0.95, 2.0], ["risco_4", -1.9, -0.5, 1.3, 0.3], ["risco_4", -0.9, 0.0, 1.5, 1.3], ["risco_4", 0.1, 0.5, 1.7, 2.6], ["risco_1", 2.0, 2.2, 1.25, 4.0]]:
		var n := Materiales.pieza("riscos", r[0])
		piedras.add_child(n)
		var q := PIEDRAS + Vector2(r[1], r[2])
		n.position = Vector3(q.x, altura(q.x, q.y) - 0.06 + (0.10 if r[0] == "risco_4" else 0.0), q.y)
		n.rotation.y = r[4]
		n.scale = Vector3.ONE * r[3]
	aire.bancos([Vector4(-9, -9, 12, 2.4), Vector4(10, -12, 12, 2.6), Vector4(-11, 6, 12, 2.4), Vector4(12, 2, 12, 2.4)])
	for b in aire._bancos:
		b.reparent(mosaico)
	reflejo.encender(false)
	_mover()


func _copiar(ts: Array[Transform3D], b: Basis, q: Vector2, sube: float, margen: float) -> void:
	for i in [-1, 0, 1]:
		for k in [-1, 0, 1]:
			var x: float = q.x + i * P
			var z: float = q.y + k * P
			if maxf(absf(x), absf(z)) < P / 2 + margen:
				ts.append(Transform3D(b, Vector3(x, altura(x, z) + sube, z)))


func _multi(malla: Mesh, ts: Array[Transform3D], sombra: bool, mat: Material = null) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	if mat == null:         # los árboles traen dos materiales: se les ponen a la malla
		malla = malla.duplicate()
		for i in malla.get_surface_count():
			malla.surface_set_material(i, Materiales.de(malla.surface_get_material(i)))
	mm.mesh = malla
	mm.instance_count = ts.size()
	for i in ts.size():
		mm.set_instance_transform(i, ts[i])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	if mat:
		mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if sombra else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mosaico.add_child(mi)


## Una taza más sobre el tocón, con su café.
func poner_tazas(n: int) -> void:
	for t in tazas:
		t.queue_free()
	tazas.clear()
	for i in n:
		var t := Materiales.pieza("cocina", "taza_clara")
		tocon.add_child(t)
		t.scale = Vector3.ONE / 1.25
		var a := 0.7 + i * 2.1
		var r := 0.0 if n == 1 else 0.115
		t.position = Vector3(cos(a) * r, 0.452, sin(a) * r)
		t.rotation.y = a * 1.7
		t.add_child(Materiales.pieza("cocina", "cafe"))
		tazas.append(t)


## La copia más cercana de un punto del pedazo.
func cerca_de(q: Vector2, de: Vector3) -> Vector2:
	return q + Vector2(roundf((de.x - q.x) / P), roundf((de.z - q.y) / P)) * P


func empujar(pos: Vector3, r := 0.28) -> Vector3:
	# los troncos se guardan una sola vez: se empuja dentro del pedazo y se vuelve a la copia
	var c := Vector2(roundf(pos.x / P), roundf(pos.z / P)) * P
	var q := Vector3(pos.x - c.x, pos.y, pos.z - c.y)
	for o in _base:
		for i in [-1, 0, 1]:
			for k in [-1, 0, 1]:
				var p := Vector2(o.x + float(i) * P, o.y + float(k) * P)
				var d := Vector2(q.x - p.x, q.z - p.y)
				var m := o.z + r
				if d.length_squared() < m * m:
					var e := d.normalized() * m if d.length() > 0.001 else Vector2(m, 0)
					q.x = p.x + e.x
					q.z = p.y + e.y
	return Vector3(q.x + c.x, pos.y, q.z + c.y)


func _mover() -> void:
	mosaico.position = Vector3(casilla.x * P, 0, casilla.y * P)


func _process(_dt: float) -> void:
	var c := get_viewport().get_camera_3d()
	if c == null:
		return
	var o := c.global_position
	var n := Vector2i(roundi(o.x / P), roundi(o.z / P))
	if n != casilla:
		casilla = n
		_mover()
	var m := cerca_de(TOCON, o) - TOCON
	tocon.position = Vector3(TOCON.x + m.x, altura(TOCON.x, TOCON.y), TOCON.y + m.y)
	m = cerca_de(PIEDRAS, o) - PIEDRAS
	piedras.position = Vector3(m.x, 0, m.y)


func suelo_de(x: float, z: float, _y := 0.0) -> String:
	return "paso_tablas" if false else ("paso_musgo" if _color_suelo(x, z).r > 0.5 else "paso")


func reponer() -> void:
	luz("noche")
	casilla = Vector2i.ZERO
	_mover()
	poner_tazas(0)
	piedras.visible = true
	RenderingServer.global_shader_parameter_set("periodo", P)


func _exit_tree() -> void:
	RenderingServer.global_shader_parameter_set("periodo", 100000.0)
