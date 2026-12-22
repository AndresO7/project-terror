extends Mundo
## La ladera quemada. Nadie acampa ahí: no hay sombra ni agua. Sube hacia el norte (-z).

const UNA := Vector2(0.0, -2.0)          ## el centro de la raya
const ANCHO := 4.2
const LARGO := 9.2
const CAMION := Vector2(5.2, 13.2)
var camioneta: Node3D


func armar() -> void:
	relieve = 0.30
	lejos = 420.0
	piso = "paso_ceniza"
	texturas = {"suelo": "ceniza", "musgo": "musgo", "tierra": "tierra", "grano": "grano"}
	limites = Rect2(-12, -15, 25, 31)
	caminos = [[PackedVector2Array([Vector2(-34, 15.0), Vector2(-10, 14.6), Vector2(2, 14.8), Vector2(20, 14.0), Vector2(40, 16)]), 1.7]]
	planos = [{"c": CAMION, "r": 3.0, "y": 0.0}]
	terreno(120, 0.6, Vector2(0, -8))
	camioneta = Materiales.modelo("camioneta")
	poner(camioneta, CAMION.x, CAMION.y, deg_to_rad(80))
	for k in [-1.6, -0.5, 0.6, 1.7]:
		obstaculos.append(Vector3(CAMION.x + k, CAMION.y, 1.0))
	# troncos negros, ralos; los de adelante no tapan la hilera
	var linea := hilera(0.5)
	var puestos: Array[Vector2] = []
	for intento in 1500:
		if puestos.size() >= 96:
			break
		var q := Vector2(rng.randf_range(-52, 52), rng.randf_range(-52, 30))
		if absf(q.x) < 7.0 and q.y > -13.5 and q.y < 13.0 or q.y > 9.5 and q.y < 18.5:
			continue
		if puestos.any(func(p): return p.distance_to(q) < 3.6) or _dist_linea(linea, q - UNA) < 1.2:
			continue
		puestos.append(q)
		var k: int = [0, 0, 1, 1, 1, 2][rng.randi() % 6]
		_quemado(k, q, rng.randf_range(0.8, 1.25), 0.0)
	_quemado(2, Vector2(-6.6, 4.4), 1.1, 0.0)
	_quemado(0, Vector2(8.4, -3.4), 1.0, 0.0)
	_quemado(1, Vector2(-9.0, -6.2), 1.0, 0.0)
	for c in [[Vector2(-9.0, 1.6), 0.5], [Vector2(8.8, 3.4), 2.4], [Vector2(-3.0, -14.6), 1.2]]:      # caídos
		_quemado(0, c[0], 0.9, PI / 2 - 0.06, c[1])
	for r in [["risco_1", -11.5, -2.0, 1.0], ["risco_2", 9.8, -8.0, 1.2], ["risco_4", 3.6, 6.4, 1.0], ["risco_2", -7.6, 8.8, 0.8], ["risco_3", 15.0, -14.0, 1.2], ["risco_1", -17.0, 6.0, 1.3], ["risco_4", -2.8, 5.2, 0.8]]:
		var n := Materiales.pieza("riscos", r[0])
		poner(n, r[1], r[2], r[1] * 1.7, r[3], 0.05)
		if r[0] != "risco_4":
			obstaculos.append(Vector3(r[1], r[2], {"risco_1": 1.1, "risco_2": 0.6, "risco_3": 1.8}[r[0]] * r[3]))
	# lo que vuelve después de un incendio
	var libre := func(x: float, z: float, _r: float) -> bool:
		return z < 12.6 or z > 16.8
	var mancha := func(x: float, z: float, r: float) -> bool:
		return ruido.get_noise_2d(x * 4.0 + 77.0, z * 4.0) > 0.16 and libre.call(x, z, r)
	esparcir(Materiales.malla("plantas", "pasto"), Materiales.crear("pasto", {"tinte": Color(0.92, 1.0, 0.70)}), 420, Vector2(0, -2), 26.0, Vector2(0.45, 0.95), mancha, false, false)
	esparcir(Materiales.malla("plantas", "helecho_b"), Materiales.crear("helecho"), 70, Vector2(0, -4), 24.0, Vector2(0.45, 0.85), mancha, false, false)
	esparcir(Materiales.malla("plantas", "pasto_seco"), Materiales.crear("pasto_seco"), 190, Vector2(0, 2), 26.0, Vector2(0.4, 0.8), libre, false, false)
	for i in 3:
		esparcir(Materiales.malla("plantas", "piedra_%d" % i), Materiales.crear("granito"), 40, Vector2(0, -2), 26.0, Vector2(0.4, 1.0), libre, true, true, -0.04)
	for i in 2:
		esparcir(Materiales.malla("plantas", "rama_%d" % i), Materiales.crear("corteza_quemada"), 80, Vector2(0, -2), 26.0, Vector2(0.6, 1.1), libre, true, true, 0.0)
	_cerro()
	aire.bancos([Vector4(-26, -18, 26, 4.0), Vector4(20, -26, 26, 4.0), Vector4(-24, 14, 20, 3.0), Vector4(26, 8, 20, 3.0)])
	reflejo.encender(false)


func _quemado(k: int, q: Vector2, escala: float, acuesta: float, giro := -1.0) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = Materiales.malla("quemado_%d" % (k + 1), "quemado_%d" % (k + 1))
	mi.set_surface_override_material(0, Materiales.de(mi.mesh.surface_get_material(0)))
	poner(mi, q.x, q.y, giro if giro >= 0.0 else rng.randf() * TAU, escala, 0.05)
	if acuesta > 0.0:
		mi.rotate_object_local(Vector3.RIGHT, acuesta)
		mi.position.y += 0.22
	else:
		obstaculos.append(Vector3(q.x, q.y, [0.32, 0.45, 0.26][k] * escala * 1.15))


## La curva y la raya, en metros, alrededor de UNA. Una sola línea: empieza en la curva y termina en la raya.
static func hilera(paso := 0.05) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in 121:
		var a := PI * i / 120.0
		# más ancha arriba: la ladera se ve en escorzo y tiene que seguir pareciendo redonda
		p.append(Vector2(signf(cos(a)) * pow(absf(cos(a)), 0.60) * ANCHO * (1.0 + 0.26 * sin(a)), -pow(sin(a), 0.66) * LARGO))
	for i in range(1, 41):
		var t := i / 40.0
		p.append(Vector2(lerpf(-ANCHO, ANCHO, t), 0.55 * sin(t * PI)))
	var c := Curve2D.new()
	for q in p:
		c.add_point(q)
	c.bake_interval = paso
	return c.get_baked_points()


func altura(x: float, z: float) -> float:
	return super.altura(x, z) + _rampa(x, z)


func _rampa(x: float, z: float) -> float:
	var d := maxf(9.0 - z, 0.0)
	var y := d * d / (d + 4.0) * 0.55
	# hacia el oeste la ladera se cae, y se ve el cerro de enfrente
	y *= 1.0 - 0.75 * suave(18.0, 46.0, -x)
	return y


## El cerro de enfrente. Su perfil es el de alguien acostado de lado, pero nadie tiene por qué notarlo.
func _cerro() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var alto := func(u: float) -> float:      # u de 0 a 1 a lo largo: pies, cadera, cintura, hombro, cabeza
		return 6.0 + 40.0 * exp(-pow((u - 0.44) / 0.105, 2.0)) + 33.0 * exp(-pow((u - 0.69) / 0.080, 2.0)) + 17.0 * exp(-pow((u - 0.24) / 0.14, 2.0)) + 21.0 * exp(-pow((u - 0.86) / 0.050, 2.0)) + 1.8 * ruido.get_noise_1d(u * 900.0)
	var ts: Array[Transform3D] = []
	var centro := Vector3(-235, -12, -40)
	var eje := Vector3(0.30, 0, -1.0).normalized()
	var lado := Vector3(eje.z, 0, -eje.x)
	var n := 60
	var m := 12
	var p := func(i: int, j: int) -> Vector3:
		var u := i / float(n)
		var w := (j / float(m) - 0.5) * 2.0
		var h: float = alto.call(u)
		return centro + eje * (u - 0.5) * 330.0 + lado * w * (46.0 + h * 0.7) + Vector3(0, h * cos(w * PI / 2.0) - 8.0 * absf(w), 0)
	for i in n:
		for j in m:
			for q in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j], [i + 1, j + 1], [i, j + 1]]:
				st.set_color(Color(0.085, 0.105, 0.065))
				st.add_vertex(p.call(q[0], q[1]))
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = Materiales.crear("pinito")
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	for k in 4200:
		var a := rng.randf() * n
		var b := rng.randf() * m
		var o: Vector3 = p.call(int(a), int(b)).lerp(p.call(int(a) + 1, int(b) + 1), rng.randf())
		ts.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.28, 0.55)), o))
	for g in 2:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = Materiales.malla("lejos", "pinito_%d" % g)
		var l := ts.slice(g * 2100, (g + 1) * 2100)
		mm.instance_count = l.size()
		for i in l.size():
			mm.set_instance_transform(i, l[i])
		var x := MultiMeshInstance3D.new()
		x.multimesh = mm
		x.material_override = Materiales.crear("pinito")
		x.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(x)


func reponer() -> void:
	luz("mediodia")
