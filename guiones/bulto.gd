class_name Bulto
extends Node3D
## Un bulto en la hojarasca: oculto -> descubierto -> en_mano -> cortado o devuelto -> tapado.
## La hojarasca es de hojas sueltas que se apartan arrastrando; no hay barra de progreso.

enum E {OCULTO, DESCUBIERTO, EN_MANO, CORTADO, DEVUELTO, TAPADO}
const RADIO := 0.15

var tipo := "matsutake_a"
var estado := E.OCULTO
var mundo: Mundo
var hojas: Array[Dictionary] = []    ## casa: Vector3, pos: Vector3, giro: Basis, malla: int, i: int
var _mm: Array[MultiMeshInstance3D] = []
var loma: MeshInstance3D
var hueco: MeshInstance3D
var hongo: Node3D
var _loma_y := 1.0


static func familia(t: String) -> String:
	return t.get_slice("_", 0)


func armar(m: Mundo, t: String, semilla := 0) -> void:
	mundo = m
	tipo = t
	var rng := RandomNumberGenerator.new()
	rng.seed = 77 + semilla
	loma = MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = RADIO
	s.height = RADIO * 2
	s.is_hemisphere = false
	s.radial_segments = 28
	s.rings = 14
	loma.mesh = s
	loma.scale = Vector3(1.0, 0.36, 1.0)
	loma.position.y = -0.006
	loma.material_override = _mat_tierra(Color(0.95, 0.9, 0.85))
	add_child(loma)
	hueco = MeshInstance3D.new()
	var q := CylinderMesh.new()
	q.top_radius = 0.085
	q.bottom_radius = 0.05
	q.height = 0.004
	q.radial_segments = 18
	hueco.mesh = q
	hueco.position.y = 0.007
	hueco.material_override = _mat_tierra(Color(0.42, 0.36, 0.32))
	hueco.visible = false
	add_child(hueco)
	hongo = Materiales.pieza("hongos", tipo)
	add_child(hongo)
	hongo.position.y = -0.045 if tipo != "pina" else -0.012
	hongo.rotation = Vector3(rng.randf_range(-0.12, 0.12), rng.randf() * TAU, rng.randf_range(-0.12, 0.12)) if tipo != "pina" else Vector3(1.1, rng.randf() * TAU, 0.2)
	hongo.visible = false
	# hojas y agujas encima de la loma
	var mallas: Array[Mesh] = []
	for i in 4:
		mallas.append(Materiales.malla("plantas", "hoja_%d" % i))
	mallas.append(Materiales.malla("plantas", "agujas"))
	var cuenta := [0, 0, 0, 0, 0]
	for i in 84:
		var r := RADIO * 1.25 * sqrt(rng.randf())
		var a := rng.randf() * TAU
		var p := Vector3(cos(a) * r, 0, sin(a) * r)
		var k := 4 if i % 5 < 3 else rng.randi_range(0, 3)
		var y := _alto_loma(r) + rng.randf() * 0.008 + 0.002
		var inc := Vector3(p.z, 0, -p.x) * (2.6 if r < RADIO else 0.8)
		var b := Basis.from_euler(Vector3(inc.x + rng.randf_range(-0.2, 0.2), rng.randf() * TAU, inc.z + rng.randf_range(-0.2, 0.2))).scaled(Vector3.ONE * (rng.randf_range(0.55, 0.95) if k < 4 else rng.randf_range(1.0, 1.7)))
		hojas.append({"casa": Vector3(p.x, y, p.z), "pos": Vector3(p.x, y, p.z), "giro": b, "malla": k, "i": cuenta[k]})
		cuenta[k] += 1
	for k in 5:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mallas[k]
		mm.instance_count = cuenta[k]
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = _mat_hojas() if k < 4 else _mat_agujas()
		add_child(mi)
		_mm.append(mi)
	_actualizar()


static var _mh: Material
static var _ma: Material
static func _mat_hojas() -> Material:
	if _mh == null:
		_mh = Materiales.crear("hojas")
	return _mh


static func _mat_agujas() -> Material:
	if _ma == null:
		_ma = Materiales.crear("agujas")
	return _ma


static func _mat_tierra(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = Materiales.tex("suelo")
	m.albedo_color = c
	m.normal_enabled = true
	m.normal_texture = Materiales.tex("suelo_n")
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE * (1.0 / 1.7)
	m.roughness = 1.0
	return m


func _alto_loma(r: float) -> float:
	return 0.36 * sqrt(maxf(0.0, RADIO * RADIO - r * r)) * _loma_y


func _actualizar() -> void:
	for h in hojas:
		_mm[h.malla].multimesh.set_instance_transform(h.i, Transform3D(h.giro, h.pos))


## Aparta la hojarasca. p y d en metros, en el plano local del suelo.
func barrer(p: Vector2, d: Vector2) -> int:
	var n := 0
	for h in hojas:
		var q := Vector2(h.pos.x, h.pos.z)
		var l := q.distance_to(p)
		if l < 0.095:
			var f := 1.0 - l / 0.095
			var e := d * (0.55 + 0.75 * f) + (q - p).normalized() * d.length() * 0.35
			q += e
			if q.length() > 0.42:
				q = q.normalized() * 0.42
			h.pos.x = q.x
			h.pos.z = q.y
			h.pos.y = maxf(_alto_loma(q.length()), 0.0) + 0.004 + fmod(float(h.i) * 0.37, 1.0) * 0.012
			h.giro = Basis(Vector3.UP, e.x * 9.0) * Basis(Vector3.RIGHT, e.y * 5.0) * h.giro
			n += 1
	if n > 0:
		_actualizar()
	return n


## Cuánto se despejó el centro: 0 tapado, 1 limpio.
func despejado() -> float:
	var tot := 0
	var fuera := 0
	for h in hojas:
		if Vector2(h.casa.x, h.casa.z).length() < 0.105:
			tot += 1
			if Vector2(h.pos.x, h.pos.z).length() > 0.115:
				fuera += 1
	return float(fuera) / maxf(tot, 1)


func descubrir() -> void:
	estado = E.DESCUBIERTO
	hongo.visible = true
	hueco.visible = true
	var tw := create_tween()
	tw.tween_method(func(t: float):
		_loma_y = 1.0 - t
		loma.scale.y = 0.36 * (1.0 - t) + 0.02
		loma.position.y = -0.006 - 0.02 * t
		for h in hojas:
			if Vector2(h.pos.x, h.pos.z).length() < RADIO:
				h.pos.y = minf(h.pos.y, _alto_loma(Vector2(h.pos.x, h.pos.z).length()) + 0.012)
		_actualizar(), 0.0, 1.0, 0.35)


## Devuelve hojas al hueco según se arrastra. Devuelve cuánto queda por tapar.
func tapar(cuanto: float) -> float:
	var falta := 0.0
	for h in hojas:
		var casa := Vector3(h.casa.x * 0.8, 0.010 + 0.012 * fmod(float(h.i) * 0.37, 1.0), h.casa.z * 0.8)
		h.pos = h.pos.lerp(casa, clampf(cuanto, 0.0, 1.0))
		falta += Vector2(h.pos.x - casa.x, h.pos.z - casa.z).length()
	_actualizar()
	return falta / hojas.size()


## Para el autopiloto y para los bultos ya hechos.
func dejar_tapado() -> void:
	tapar(1.0)
	estado = E.TAPADO
