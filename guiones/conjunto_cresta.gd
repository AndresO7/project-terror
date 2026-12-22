extends Mundo
## La cresta y, abajo, el valle entero. Todo lo que se jugó cabe ahí: la carretera, los puestos, el lago.
## La silueta es la misma de datos/posturas/mejor_lugar.json, a otra escala. Nadie dice qué es.

const ESCALA := 940.0                       ## metros por unidad de la postura: mide casi dos kilómetros
const CENTRO := Vector2(70.0, -1085.0)      ## dónde cae el origen de la postura
const CARRETERA := [Vector2(1.10, 1.05), Vector2(0.72, 0.66), Vector2(0.40, 0.20), Vector2(0.34, -0.06), Vector2(0.24, -0.34), Vector2(0.33, -0.60), Vector2(0.60, -0.86), Vector2(0.72, -1.4)]
var agua: MeshInstance3D
var raya: MeshInstance3D
var dia := 0.0
var _mraya: ShaderMaterial
var _linea: PackedVector2Array                ## la silueta en el mundo
var _camino: PackedVector2Array
var _lago: Vector2
var _claro: Vector2
var _quemado: Vector2


## De la postura al mundo: la cabeza a la derecha y la cara hacia quien mira.
static func lugar(p: Vector2) -> Vector2:
	return CENTRO + Vector2(-p.y, p.x) * ESCALA


func armar() -> void:
	relieve = 0.20
	lejos = 7000.0
	piso = "paso_roca"
	texturas = {"suelo": "granito", "musgo": "musgo", "tierra": "tierra", "grano": "grano"}
	limites = Rect2(-6.5, -2.4, 13, 17.5)
	caminos = [[PackedVector2Array([Vector2(2.5, 22), Vector2(1.6, 14), Vector2(-0.8, 8), Vector2(0.4, 3), Vector2(0, -1)]), 0.7]]
	_lago = lugar(Vector2(0.045, -0.700))
	_claro = lugar(Vector2(0.175, -0.700))
	_quemado = lugar(Vector2(0.315, -0.800))
	var f: Dictionary = Contorno.forma("mejor_lugar")
	for p in f.puntos:
		_linea.append(lugar(Vector2(p[0], p[1])))
	var cc := PackedVector2Array()
	for p in CARRETERA:
		cc.append(lugar(p))
	_camino = curva(cc, 14.0)
	terreno(56, 0.5, Vector2(0, -2))
	_valle()
	_arboles()
	_raya()
	_cosas()
	# aquí arriba: riscos, pasto y unos pinos que no crecieron
	for r in [["risco_3", -5.6, 3.2, 0.9, 0.3], ["risco_1", 4.9, 1.6, 1.1, 1.0], ["risco_1", -4.4, -2.0, 0.9, 2.2], ["risco_2", 3.2, -2.6, 0.8, 0.6], ["risco_3", 6.6, 7.6, 1.1, 2.0], ["risco_1", -4.0, 10.6, 1.3, 4.1], ["risco_2", 2.6, 6.0, 0.9, 3.0], ["risco_4", 1.6, 0.2, 1.4, 0.2],
			["risco_4", -1.8, 4.6, 1.5, 1.2], ["risco_4", 0.9, 9.0, 1.4, 2.2], ["risco_3", -7.6, 15.0, 1.2, 1.1], ["risco_1", 5.4, 13.0, 1.0, 5.0], ["risco_4", -2.6, -1.4, 1.2, 0.4]]:
		var n := Materiales.pieza("riscos", r[0])
		poner(n, r[1], r[2], r[4], r[3], 0.08)
		if r[0] != "risco_4":
			obstaculos.append(Vector3(r[1], r[2], {"risco_1": 1.0, "risco_2": 0.58, "risco_3": 1.7}[r[0]] * r[3]))
	for a in [["joven_2", -6.4, 7.4, 1.0], ["joven_1", 5.6, 4.6, 1.1], ["joven_2", 7.4, 11.0, 1.1], ["joven_1", -5.0, 0.6, 0.9], ["abeto_4", -8.6, 11.6, 0.7], ["abeto_4", 8.6, 16.0, 0.8], ["seco_1", 8.2, 2.6, 0.6], ["abeto_4", -7.4, 18.6, 0.9], ["abeto_2", 11.0, 20.0, 0.8], ["abeto_2", -12.0, 16.0, 0.8]]:
		arbol(a[0], a[1], a[2], a[1] * 3.0, a[3])
	var libre := func(x: float, z: float, _r: float) -> bool: return z > -5.0
	esparcir(Materiales.malla("plantas", "pasto"), Materiales.crear("pasto"), 260, Vector2(0, 5), 15.0, Vector2(0.4, 0.9), libre, false, false)
	esparcir(Materiales.malla("plantas", "pasto_seco"), Materiales.crear("pasto_seco"), 220, Vector2(0, 4), 15.0, Vector2(0.45, 0.9), libre, false, false)
	for i in 3:
		esparcir(Materiales.malla("plantas", "piedra_%d" % i), Materiales.crear("granito"), 60, Vector2(0, 4), 14.0, Vector2(0.35, 0.8), libre, true, true, -0.04)
	aire._cielo.set_shader_parameter("lejania", 3.0)      # desde aquí no hay árboles contra el cielo


# ------------------------------------------------------------ alturas
func altura(x: float, z: float) -> float:
	if z > -3.0:
		var y := super.altura(x, z)
		y -= 6.0 * suave(2.0, 18.0, z) + 0.9 * maxf(z - 16.0, 0.0) * 0.4
		y += 0.05 * maxf(absf(x) - 5.0, 0.0) ** 2.0 * (0.25 if z > 0.0 else -0.1)
		return y - 0.35 * suave(-1.6, -3.0, z)
	return super.altura(x, -3.0) - 0.35 + _abajo(x, z)


## El valle: cae de la cresta, se abre y vuelve a subir del otro lado, como una platea.
func _abajo(x: float, z: float) -> float:
	var d := -z - 3.0
	var y := -455.0 * (1.0 - exp(-d / 150.0))
	y += 335.0 * suave(620.0, 1500.0, d)
	var lej := suave(1350.0, 2100.0, d)
	y += lej * (150.0 + 260.0 * (0.5 + ruido.get_noise_2d(x * 0.011 + 140.0, z * 0.007)) + 42.0 * ruido.get_noise_2d(x * 0.05, z * 0.05 + 9.0))
	y += suave(1250.0, 3000.0, absf(x - 60.0)) * (430.0 + 160.0 * ruido.get_noise_2d(x * 0.02, z * 0.02 + 300.0)) * suave(-200.0, 700.0, d + absf(x) * 0.3)
	y += suave(60.0, 260.0, d) * 26.0 * ruido.get_noise_2d(x * 0.13, z * 0.13)
	# el cerro de donde sale la línea
	var pies := lugar(Vector2(0.16, 0.99))
	y += 74.0 * exp(-Vector2((x - pies.x) / 120.0, (z - pies.y) / 80.0).length_squared())
	# el lago, plano
	var l := Vector2((x - _lago.x) / 98.0, (z - _lago.y) / 62.0).length()
	y = lerpf(_nivel() - 5.0, y, suave(0.80, 1.55, l))
	return y


func _nivel() -> float:
	var d := -_lago.y - 3.0
	return -455.0 * (1.0 - exp(-d / 150.0)) + 335.0 * suave(620.0, 1500.0, d) - 9.0


func _valle() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var xs: Array[float] = []
	var zs: Array[float] = []
	var v := -1500.0
	while v <= 1500.0:
		xs.append(v)
		v += 15.0
	xs.append_array([1750.0, 2100.0, 2600.0, 3300.0, 4300.0, 5600.0])
	for q in [1750.0, 2100.0, 2600.0, 3300.0, 4300.0, 5600.0]:
		xs.push_front(-q)
	v = -26.0
	while v >= -1700.0:
		zs.append(v)
		v -= 14.0
	zs.append_array([-1800.0, -1950.0, -2150.0, -2400.0, -2700.0, -3100.0, -3700.0, -4500.0, -5600.0])
	for z in zs:
		for x in xs:
			st.set_color(_color_valle(x, z))
			st.add_vertex(Vector3(x, altura(x, z), z))
	var n := xs.size()
	for j in zs.size() - 1:
		for i in n - 1:
			var a := j * n + i
			for q in [a, a + n, a + 1, a + 1, a + n, a + n + 1]:
				st.add_index(q)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = "valle"
	mi.mesh = st.commit()
	mi.material_override = Materiales.crear("pinito")
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _color_valle(x: float, z: float) -> Color:
	var p := Vector2(x, z)
	var g := ruido.get_noise_2d(x * 0.35 + 500.0, z * 0.35)
	var c := Color(0.024, 0.036, 0.022).lerp(Color(0.056, 0.066, 0.034), clampf(0.5 + g * 1.6, 0.0, 1.0))
	c = c.lerp(Color(0.16, 0.145, 0.070), _prado(p) * (1.0 - suave(1500.0, 1900.0, -z)) * (1.0 - suave(1300.0, 1700.0, absf(x))))
	c = c.lerp(Color(0.030, 0.027, 0.027), 1.0 - suave(62.0, 92.0, p.distance_to(_quemado)))
	c = c.lerp(Color(0.13, 0.20, 0.05), 1.0 - suave(15.0, 26.0, p.distance_to(_claro)))
	var l := Vector2((x - _lago.x) / 98.0, (z - _lago.y) / 62.0).length()
	c = c.lerp(Color(0.17, 0.155, 0.10), (1.0 - suave(1.12, 1.45, l)))
	return c


## Claros grandes de pasto seco.
func _prado(p: Vector2) -> float:
	return suave(0.27, 0.36, ruido.get_noise_2d(p.x * 0.16 + 900.0, p.y * 0.16)) * suave(150.0, 420.0, -p.y)


func _arboles() -> void:
	var celdas := {}      # para no medir contra toda la línea
	for i in _linea.size():
		celdas.get_or_add(Vector2i((_linea[i] / 40.0).floor()), []).append(_linea[i])
	var cerca := func(p: Vector2) -> float:
		var c := Vector2i((p / 40.0).floor())
		var m := 99.0
		for a in [-1, 0, 1]:
			for b in [-1, 0, 1]:
				for q in celdas.get(c + Vector2i(a, b), []):
					m = minf(m, p.distance_to(q))
		return m
	var ts := [[], [], []]
	for k in 78000:
		var p := Vector2(rng.randf_range(-2100, 2100), rng.randf_range(-2050, -34))
		if -p.y < absf(p.x) * 0.62:       # fuera de lo que se ve desde la cresta
			continue
		if _prado(p) > 0.4 and rng.randf() < 0.93:
			continue
		if cerca.call(p) < 17.0 or p.distance_to(_quemado) < 78.0 or p.distance_to(_claro) < 24.0:
			continue
		if Vector2((p.x - _lago.x) / 98.0, (p.y - _lago.y) / 62.0).length() < 1.18 or _dist_camino(p) < 13.0:
			continue
		var g := 2 if rng.randf() < 0.07 else (0 if rng.randf() < 0.6 else 1)
		ts[g].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.85, 1.5)), Vector3(p.x, altura(p.x, p.y) - 1.0, p.y)))
	for g in 3:
		_muchos("pinito_%d" % g, ts[g])
	# troncos negros en la ladera quemada: rayitas
	var neg := []
	for k in 60:
		var p := _quemado + Vector2.from_angle(rng.randf() * TAU) * 78.0 * sqrt(rng.randf())
		if cerca.call(p) > 9.0:
			neg.append(Transform3D(Basis.from_scale(Vector3(0.10, 0.7, 0.10)), Vector3(p.x, altura(p.x, p.y), p.y)))
	_muchos("pinito_0", neg, Color(0.12, 0.11, 0.11))


func _muchos(nombre: String, ts: Array, tinte := Color(1, 1, 1)) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = Materiales.malla("lejos", nombre)
	mm.instance_count = ts.size()
	for i in ts.size():
		mm.set_instance_transform(i, ts[i])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = Materiales.crear("pinito", {"tinte": tinte})
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


var _cajas_camino := {}
func _dist_camino(p: Vector2) -> float:
	if _cajas_camino.is_empty():
		for q in _camino:
			_cajas_camino.get_or_add(Vector2i((q / 30.0).floor()), []).append(q)
	var c := Vector2i((p / 30.0).floor())
	var m := 99.0
	for a in [-1, 0, 1]:
		for b in [-1, 0, 1]:
			for q in _cajas_camino.get(c + Vector2i(a, b), []):
				m = minf(m, p.distance_to(q))
	return m


## Una cinta pegada al suelo. `falta(p)` dice dónde no va.
func _cinta(l: PackedVector2Array, medio: float, sube: float, cerrada: bool, falta := Callable()) -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := l.size()
	for i in n if cerrada else n - 1:
		var a := l[i]
		var b := l[(i + 1) % n]
		if falta.is_valid() and falta.call(a):
			continue
		var da := (b - l[posmod(i - 1, n) if cerrada else maxi(i - 1, 0)]).normalized()
		var db := (l[(i + 2) % n if cerrada else mini(i + 2, n - 1)] - a).normalized()
		var P := []
		for q in [[a, da, -1.0], [a, da, 1.0], [b, db, 1.0], [b, db, -1.0]]:
			var p: Vector2 = q[0] + Vector2(-q[1].y, q[1].x) * medio * float(q[2])
			P.append(Vector3(p.x, altura(p.x, p.y) + sube, p.y))
		for k in [0, 1, 2, 0, 2, 3]:
			st.set_uv(Vector2(0.0 if k in [0, 3] else 1.0, 0.0))
			st.set_normal(Vector3.UP)
			st.add_vertex(P[k])
	return st.commit()


func _raya() -> void:
	raya = MeshInstance3D.new()
	# al meñique le falta un pedazo en la punta: es el de la ladera
	var punta := lugar(Vector2(0.318, -0.805))
	raya.mesh = _cinta(_linea, 8.0, 4.0, true, func(p: Vector2) -> bool: return p.distance_to(punta) < 40.0)
	_mraya = ShaderMaterial.new()
	_mraya.shader = load("res://materiales/raya.gdshader")
	_mraya.set_shader_parameter("grano", Materiales.tex("grano"))
	raya.material_override = _mraya
	raya.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(raya)


func _cosas() -> void:
	var r := MeshInstance3D.new()
	r.mesh = _cinta(_camino, 6.5, 2.4, false)
	r.material_override = Materiales.crear("pinito", {"tinte": Color(0.40, 0.39, 0.38)})
	r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(r)
	agua = MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(260, 170)
	agua.mesh = pm
	agua.position = Vector3(_lago.x, _nivel(), _lago.y)
	var ma := ShaderMaterial.new()
	ma.shader = load("res://materiales/lago.gdshader")
	ma.set_shader_parameter("grano", Materiales.tex("grano"))
	ma.set_shader_parameter("fondo", Color(0.20, 0.34, 0.42))
	ma.set_shader_parameter("gana", 1.5)
	ma.set_shader_parameter("destello", Color(0.17, 0.25, 0.29))
	reflejo.usar(ma)
	reflejo.alto = agua.position.y
	agua.material_override = ma
	agua.layers = Reflejo.CAPA_FUERA
	add_child(agua)
	# los puestos, bajo la rodilla; la tienda y las casas, un poco más allá
	var puestos := []
	var casas := []
	for i in _camino.size():
		if i < 1 or i >= _camino.size() - 1:
			continue
		var p := _camino[i]
		var d := (_camino[i + 1] - p).normalized()
		var q := Vector2(-d.y, d.x)
		var u := (p - CENTRO) / ESCALA            # de vuelta a la postura
		var l := Vector2(u.y, -u.x)
		var b := Basis(Vector3.UP, atan2(-d.y, d.x))
		if l.y > 0.02 and l.y < 0.24 and i % 2 == 0:
			var a := p + q * (13.0 if i % 4 else -13.0)
			puestos.append(Transform3D(b.scaled(Vector3.ONE * 1.7), Vector3(a.x, altura(a.x, a.y) + 0.5, a.y)))
		if l.y > -0.20 and l.y < -0.02 and i % 6 == 0:
			var a := p + q * 20.0
			casas.append(Transform3D(b.scaled(Vector3.ONE * 1.3), Vector3(a.x, altura(a.x, a.y), a.y)))
	_muchos("puestito", puestos)
	_muchos("casita", casas)


func reponer() -> void:
	de_dia(0.0)


## 0: la noche de la subida. 1: el día enorme.
func de_dia(t: float) -> void:
	dia = t
	mezclar_luz("noche", "cresta", t)
	_mraya.set_shader_parameter("luz", smoothstep(0.55, 0.95, t))
