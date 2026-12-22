extends Mundo
## Carretera con el puesto de Lyle, campamento con la fogata y, bajando, el claro junto al lago.

const FUEGO := Vector2(0, 0)
const PUESTO := Vector2(0.6, 10.4)
const CLARO := Vector2(-4.0, -20.5)
const CAMION := Vector2(6.4, 10.2)
var fogata: Node3D
var luz_fuego: OmniLight3D
var llamas: MeshInstance3D
var mesa: Node3D
var balanza: Node3D
var lampara: Node3D
var luz_gas: OmniLight3D
var carton: Node3D
var letras: Label3D
var camioneta: Node3D
var agua: MeshInstance3D
var orilla_: Carretera
var _polillas: Array[MeshInstance3D] = []
var _fuerza := 1.0
var brasas := 1.0                ## menos de 1: el fuego casi no alumbra
var _camion_en: Transform3D
var _meta_fuerza := 1.0


func armar() -> void:
	relieve = 0.30
	limites = Rect2(-13, -25.5, 27, 47.2)
	carretera = {"linea": curva(PackedVector2Array([Vector2(-64, 5.0), Vector2(-34, 12.6), Vector2(-14, 15.1), Vector2(0, 15.3), Vector2(14, 15.0), Vector2(34, 11.4), Vector2(64, 1.0)])), "medio": 2.7, "y": 0.02}
	caminos = [
		[PackedVector2Array([Vector2(-7, 11.7), Vector2(0, 11.6), Vector2(9.5, 11.5)]), 2.0],
		[PackedVector2Array([Vector2(-15, 20.4), Vector2(-9, 20.3), Vector2(-3, 19.9)]), 2.6],
		[PackedVector2Array([Vector2(12.6, 18.5), Vector2(14.6, 22.0)]), 1.5],
		[PackedVector2Array([Vector2(1.6, 12.0), Vector2(1.8, 6), Vector2(1.2, 2.2)]), 0.9],
		[PackedVector2Array([Vector2(-1.5, -2.8), Vector2(-3.2, -8), Vector2(-3.0, -13), CLARO + Vector2(0.6, 6.2)]), 0.6]]
	hondos = [{"c": CLARO, "r": 3.5, "h": 1.25, "plano": true}, {"c": Vector2(-5, -44), "r": 19.0, "h": 6.4}]
	musgos = [{"c": CLARO, "r": 3.7, "f": 1.35}, {"c": Vector2(-7, 4), "r": 2.0, "f": 0.7}]
	planos = [{"c": FUEGO, "r": 3.6, "y": 0.0}, {"c": PUESTO, "r": 2.6, "y": 0.0}, {"c": CAMION, "r": 3.4, "y": 0.0}, {"c": Vector2(-6.2, 3.6), "r": 2.0, "y": 0.05}, {"c": Vector2(5.4, 2.2), "r": 1.8, "y": 0.02}]
	terreno(104, 0.5, Vector2(0, -12))
	asfaltar()
	# agua del lago
	agua = MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(90, 44)
	agua.mesh = pm
	agua.position = Vector3(-6, -1.45, -50)
	var ma := ShaderMaterial.new()
	ma.shader = load("res://materiales/lago.gdshader")
	ma.set_shader_parameter("grano", Materiales.tex("grano"))
	reflejo.usar(ma)
	agua.material_override = ma
	agua.layers = Reflejo.CAPA_FUERA
	add_child(agua)
	# fogata
	fogata = Materiales.modelo("fogata")
	poner(fogata, FUEGO.x, FUEGO.y)
	var asiento: Node3D = fogata.find_child("asiento", true, false)
	asiento.position = Vector3(1.75, 0.0, -0.42)
	asiento.rotation.y = deg_to_rad(68)
	obstaculos.append(Vector3(0, 0, 0.55))
	var lena: Node3D = fogata.find_child("lena", true, false)
	lena.position = Vector3(1.5, 0.0, 1.25)
	luz_fuego = OmniLight3D.new()
	luz_fuego.light_color = Color(1.0, 0.56, 0.24)
	luz_fuego.omni_range = 11.0
	luz_fuego.omni_attenuation = 1.25
	luz_fuego.shadow_enabled = true
	luz_fuego.omni_shadow_mode = OmniLight3D.SHADOW_DUAL_PARABOLOID
	luz_fuego.light_size = 0.12
	luz_fuego.shadow_normal_bias = 3.0
	luz_fuego.shadow_bias = 0.08
	add_child(luz_fuego)
	luz_fuego.position = Vector3(0, 0.52, 0)
	llamas = MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(0.62, 0.86)
	llamas.mesh = qm
	var fm := ShaderMaterial.new()
	fm.shader = load("res://materiales/fuego.gdshader")
	llamas.material_override = fm
	llamas.position = Vector3(0, 0.46, 0)
	llamas.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(llamas)
	# puesto de Lyle: la mesa mira a la carretera (+z)
	mesa = Node3D.new()
	add_child(mesa)
	mesa.position = Vector3(PUESTO.x, altura(PUESTO.x, PUESTO.y), PUESTO.y)
	mesa.rotation.y = PI
	mesa.add_child(Materiales.modelo("puesto"))
	balanza = Materiales.modelo("balanza")
	mesa.add_child(balanza)
	balanza.position = Vector3(-0.02, 0.816, 0.02)
	balanza.rotation.y = deg_to_rad(12)
	lampara = Materiales.modelo("lampara_gas")
	mesa.add_child(lampara)
	lampara.position = Vector3(-0.50, 0.816, -0.24)
	luz_gas = OmniLight3D.new()
	luz_gas.light_color = Color(1.0, 0.74, 0.42)
	luz_gas.light_energy = 3.4
	luz_gas.omni_range = 7.0
	luz_gas.omni_attenuation = 1.1
	luz_gas.shadow_enabled = true
	luz_gas.omni_shadow_mode = OmniLight3D.SHADOW_DUAL_PARABOLOID
	luz_gas.light_size = 0.03
	luz_gas.shadow_bias = 0.04
	lampara.add_child(luz_gas)
	luz_gas.position = Vector3(0, 0.42, 0.0)
	for i in 5:
		var po := MeshInstance3D.new()
		var pq := QuadMesh.new()
		pq.size = Vector2(0.013, 0.009)
		po.mesh = pq
		var pmat := StandardMaterial3D.new()
		pmat.albedo_color = Color(0.34, 0.27, 0.18)
		pmat.cull_mode = BaseMaterial3D.CULL_DISABLED
		pmat.roughness = 1.0
		po.material_override = pmat
		po.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		lampara.add_child(po)
		_polillas.append(po)
	carton = Materiales.modelo("carton")
	mesa.add_child(carton)
	carton.position = Vector3(0.52, 1.03, -0.06)
	carton.rotation = Vector3(deg_to_rad(12), deg_to_rad(22), deg_to_rad(2))
	letras = Label3D.new()
	letras.font = load("res://fuentes/CaveatBrush_400Regular.ttf")
	letras.font_size = 260
	letras.pixel_size = 0.00098
	letras.modulate = Color(0.10, 0.075, 0.065)
	letras.outline_size = 0
	letras.shaded = true
	letras.alpha_cut = Label3D.ALPHA_CUT_DISCARD
	letras.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	letras.line_spacing = -40
	letras.position = Vector3(0, 0, -0.024)
	letras.rotation = Vector3(0, PI, deg_to_rad(-3))
	carton.add_child(letras)
	obstaculos.append(Vector3(PUESTO.x - 0.5, PUESTO.y, 0.42))
	obstaculos.append(Vector3(PUESTO.x + 0.5, PUESTO.y, 0.42))
	obstaculos.append(Vector3(PUESTO.x, PUESTO.y, 0.42))
	obstaculos.append(Vector3(PUESTO.x + 1.25, PUESTO.y, 0.4))
	obstaculos.append(Vector3(PUESTO.x - 1.25, PUESTO.y, 0.4))
	camioneta = Materiales.modelo("camioneta")
	poner(camioneta, CAMION.x, CAMION.y, deg_to_rad(96))
	_camion_en = camioneta.transform
	for k in [-1.6, -0.5, 0.6, 1.7]:
		obstaculos.append(Vector3(CAMION.x + k, CAMION.y, 1.0))
	# carpas
	for c in [["carpa", -6.2, 3.6, -1.1], ["carpa_b", 5.4, 2.2, 1.9], ["carpa_b", -8.6, -2.2, -1.9], ["carpa", 7.6, -3.8, 2.4]]:
		var n := Materiales.modelo(c[0])
		poner(n, c[1], c[2], c[3], 1.12)
		obstaculos.append(Vector3(c[1], c[2], 1.15))
	orilla_ = Carretera.new()
	add_child(orilla_)
	orilla_.armar(self)
	var libre := func(x: float, z: float, r: float) -> bool:
		var p := Vector2(x, z)
		if p.distance_to(FUEGO) < 6.4 + r or p.distance_to(CLARO) < 5.6 + r:
			return false
		if _dist_linea(carretera.linea, p) < 3.9 + r or (z > 6.0 and z < 12.0 and x > -4.0 and x < 10.5):
			return false
		if z > 17.5 and z < 21.6 and x > -17.0 and x < 0.0:      # el patio de la tienda, a la vista
			return false
		if z < -26.0 and z > -64.0 and absf(x + 6.0) < 40.0:
			return false
		if _dist_linea(caminos[3][0], p) < 1.4 + r or _dist_linea(caminos[4][0], p) < 1.7 + r:
			return false
		for o in obstaculos:
			if p.distance_to(Vector2(o.x, o.y)) < o.z + r + 0.6:
				return false
		return p.distance_to(Vector2(-3.4, 6.6)) > 0.7 + r and p.distance_to(Vector2(-7.2, 7.6)) > 0.7 + r
	# los dos troncos de la hamaca van fijos
	for a in [Vector2(-3.0, 7.4), Vector2(-7.4, 6.2)]:
		arbol("abeto_2", a.x, a.y, a.x, 0.75)
	bosque(128, Rect2(-40, -82, 80, 124), 2.9, libre, 24.0, Vector2(0, -8))
	var bajo := func(x: float, z: float, r: float) -> bool:
		var p := Vector2(x, z)
		if p.distance_to(FUEGO) < 0.7 or p.distance_to(CLARO) < 4.6:
			return false
		for c in caminos:
			if _dist_linea(c[0], p) < c[1] * 0.75 or _dist_linea(carretera.linea, p) < 3.0:
				return false
		return p.distance_to(FUEGO) > 3.2 or (r < 0.2 and rng.randf() < 0.22)
	sotobosque(Vector2(0, 0), 13.0, bajo, 0.8)
	sotobosque(CLARO + Vector2(0.5, 2.5), 9.5, bajo, 0.8)
	sotobosque(Vector2(1.0, 21.0), 11.0, bajo, 0.45)
	aire.bancos([Vector4(-14, -6, 15, 3.2), Vector4(12, -9, 16, 3.4), Vector4(-2, -15, 14, 2.6), Vector4(-12, -24, 18, 3.0), Vector4(9, -26, 18, 3.0), Vector4(-4, -34, 26, 2.6),
		Vector4(14, 6, 13, 3.0), Vector4(-15, 14, 15, 2.6), Vector4(9, 19, 14, 2.6), Vector4(22, 15, 16, 2.8), Vector4(-6, 27, 18, 3.6), Vector4(-20, -1, 14, 3.4), Vector4(-16, -44, 30, 3.2), Vector4(10, -46, 30, 3.2)])
	# helechos en el borde del claro
	var orilla := func(x: float, z: float, _r: float) -> bool:
		var d := Vector2(x, z).distance_to(CLARO)
		return d > 4.6 and d < 6.4 and _dist_linea(caminos[4][0], Vector2(x, z)) > 1.0 and z > CLARO.y - 4.6
	esparcir(Materiales.malla("plantas", "helecho"), Materiales.crear("helecho"), 230, CLARO, 6.5, Vector2(0.6, 1.2), orilla, false, false)


func _luces_de_noche(n: float) -> void:
	if orilla_:
		orilla_.encender(1.0 if n > 0.6 else 0.0)


func reponer() -> void:
	luz("noche")
	carton.visible = true
	mesa.visible = true
	luz_gas.visible = true
	lampara.visible = true
	balanza.visible = true
	camioneta.transform = _camion_en
	camioneta.visible = true
	orilla_.visible = true
	brasas = 1.0
	fuego(1.0)


## Fuerza del fuego: 0 brasas, 1 encendido.
func fuego(f: float, ya := true) -> void:
	_meta_fuerza = f
	if ya:
		_fuerza = f


func escribir(t: String, tam := 260) -> void:
	letras.text = t
	letras.font_size = tam


func _process(dt: float) -> void:
	# un solo plano de reflejo: el lago al bajar al claro, la carretera y los charcos arriba
	var ojo := get_viewport().get_camera_3d()
	if ojo:
		reflejo.alto = agua.position.y if ojo.global_position.z < -7.0 else 0.0
	_fuerza = move_toward(_fuerza, _meta_fuerza, dt * 0.35)
	var t := Time.get_ticks_msec() * 0.001
	var tiembla := 0.86 + 0.09 * sin(t * 9.1) + 0.05 * sin(t * 23.0 + 1.3) + 0.04 * sin(t * 4.3)
	luz_fuego.light_energy = lerpf(2.2, 5.4, _fuerza) * tiembla * brasas
	luz_fuego.light_color = Color(1.0, 0.36, 0.14).lerp(Color(1.0, 0.60, 0.28), _fuerza)
	luz_fuego.position = Vector3(0.03 * sin(t * 7.0), lerpf(0.52, 0.90, _fuerza) + 0.02 * sin(t * 11.0), 0.03 * cos(t * 5.0))
	llamas.visible = _fuerza > 0.04
	llamas.scale = Vector3.ONE * lerpf(0.35, 1.0, _fuerza)
	llamas.position.y = 0.10 + 0.40 * llamas.scale.y
	(llamas.material_override as ShaderMaterial).set_shader_parameter("fuerza", _fuerza)
	for i in _polillas.size():      # polillas: vueltas torcidas alrededor de la lámpara
		var a := t * (2.3 + 0.7 * i) * (1.0 if i % 2 else -1.0) + i * 1.9
		var r := 0.17 + 0.09 * sin(t * 1.7 + i * 2.1) + 0.03 * sin(t * 13.0 + i)
		_polillas[i].position = Vector3(cos(a) * r, 0.24 + 0.13 * sin(t * (1.3 + 0.2 * i) + i * 3.0) + 0.02 * sin(t * 17.0 + i), sin(a) * r)
		_polillas[i].rotation = Vector3(-1.2 + 0.9 * sin(t * 38.0 + i), -a, 0.4 * sin(t * 5.0 + i))
	luz_gas.light_energy = 3.4 * (0.97 + 0.03 * sin(t * 17.0))
