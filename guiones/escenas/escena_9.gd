extends Escena
## Uña. El café que nadie sirvió, tres mañanas de decir la misma mentira, y la cosecha en la ladera.

const TAZA := Vector2(-0.10, 1.04)
const MANANAS := [[8, 20, "manana"], [9, 45, "manana"], [11, 10, "once_y_diez"]]
const CERRO := Vector3(-235, 22, -58)      ## el cerro de enfrente
const LADO := -1.0                         ## de qué lado de la camioneta se cierra el trato
var dee: Actor
var hilera: Contorno
var gente: Array[Actor] = []
var cajas: Array[Node3D] = []
var lyle: Actor
var _pila: MultiMeshInstance3D


func _init() -> void:
	conjunto = "campamento"


func preparar() -> void:
	mundo.luz("manana")
	mundo.fuego(0.22)
	mundo.luz_gas.visible = false
	Reloj.minuto_trabado = false
	Reloj.andando = true
	Reloj.poner(7, 40)
	RenderingServer.global_shader_parameter_set("viento", 1.0)


func jugar() -> void:
	await _cafe()
	for i in 3:
		await _manana(i)
	await _ladera()


# ------------------------------------------------------------ el café
func _cafe() -> void:
	Sonido.escenario({"pajaros": 0.35, "viento": 0.25, "fogata": 0.20}, 1.0)
	var tabla := _tabla()
	var t := taza_servida(tabla.global_position + Vector3(0.10, 0.0125, 0.0), 0.8)
	j.colocar(0.95, -0.62, suelo(TAZA.x, TAZA.y, 0.05), 0.85)
	j.puede_caminar = false
	ui.mirilla(true)
	await ui.fundir(0.0, 1.8)
	await esperar(0.6)
	await esperar_uso(t.global_position + Vector3(0, 0.05, 0), Textos.ui("taza"), 2.6, 26.0)
	j.congelar()
	Sonido.efecto("canasta", 0.2)
	var de := t.global_transform
	var tw := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_method(func(k: float):
		var c := j.cam.global_transform
		var a := Transform3D(c.basis * Basis.from_euler(Vector3(-0.35 * k, 0.4, 0)), c * Vector3(0.02, lerpf(-0.20, -0.105, k), lerpf(-0.42, -0.20, k)))
		t.global_transform = de.interpolate_with(a, k), 0.0, 1.0, 1.4)
	j.mirar_a(j.cam.global_position + Vector3(-0.9, -0.12, 1.0), 1.4)
	await tw.finished
	Sonido.efecto("sorbo", 0.55)
	await esperar(1.3)
	await ui.nota(Textos.d.olor.cafe, 2.6)
	await esperar(0.4)
	await ui.fundir(1.0, 1.0)
	t.queue_free()
	tabla.queue_free()


func _tabla() -> Node3D:
	var tabla := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(0.46, 0.025, 0.24)
	tabla.mesh = b
	tabla.material_override = Materiales.crear("madera", {"tinte": Color("#7a5c3a")})
	poner(tabla, TAZA.x, TAZA.y, deg_to_rad(-27), 0.03)
	return tabla


# ------------------------------------------------------------ tres mañanas
func _armar_claro(i: int) -> void:
	var c: Vector2 = mundo.CLARO
	Reloj.poner(MANANAS[i][0], MANANAS[i][1])
	mundo.luz(MANANAS[i][2])
	if dee == null:
		dee = tapado("dee", c.x - 0.10, c.y - 0.45, deg_to_rad(5.0))
		pies(c)
	dee.poner_pose("arropada")
	_hilos(i)
	# cada mañana hay una cama hecha, y cada mañana está más cerca
	if is_instance_valid(_cama):
		_cama.queue_free()
	_cama = tender_cama(c.x + [3.1, 2.3, LUGAR_LIBRE.x][i], c.y + [0.9, 0.1, LUGAR_LIBRE.y][i], deg_to_rad([-24.0, -8.0, 5.0][i]))
	dee.cara("dormida")
	dee.girar_cabeza(0, 0)
	dee.respirar(0.011)


var _cama: Node3D
var _hebras: MeshInstance3D
## Hilos blancos entre la mejilla y el musgo. La primera mañana no hay ninguno.
func _hilos(i: int) -> void:
	if is_instance_valid(_hebras):
		_hebras.queue_free()
	var n: int = [0, 7, 26][i]
	if n == 0:
		return
	var r := RandomNumberGenerator.new()
	r.seed = 5
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cab := dee.cabeza.global_transform
	var hacia := (cab * Vector3(0, 0, -1) - cab.origin).normalized()
	for k in n:
		var a := cab * Vector3(r.randf_range(-0.045, 0.055), r.randf_range(-0.10, 0.03), r.randf_range(-0.105, -0.055))
		var b := suelo(a.x + hacia.x * r.randf_range(0.05, 0.20) + r.randf_range(-0.10, 0.10), a.z + hacia.z * r.randf_range(0.05, 0.20) + r.randf_range(-0.06, 0.10), -0.01)
		var m := (a + b) * 0.5 - Vector3(0, r.randf_range(0.004, 0.028), 0)      # cuelgan un poco
		for t in [[a, m], [m, b]]:
			for l in [Vector3(0.0016, 0, 0), Vector3(0, 0, 0.0016)]:
				for q in [t[0] - l, t[0] + l, t[1] + l, t[0] - l, t[1] + l, t[1] - l]:
					st.set_normal(Vector3.UP)
					st.add_vertex(q)
	_hebras = MeshInstance3D.new()
	_hebras.mesh = st.commit()
	_hebras.material_override = Materiales.crear("almohada", {"tinte": Color(0.86, 0.85, 0.80), "emision": Color(0.8, 0.8, 0.76), "emision_fuerza": 0.18})
	_hebras.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_hebras)


func _manana(i: int) -> void:
	_armar_claro(i)
	var c: Vector2 = mundo.CLARO
	# en el negro se oye a alguien servir
	Sonido.efecto("servir", 0.40, null, 0.03)
	Sonido.escenario({"pajaros": 0.25 + 0.08 * i, "viento": 0.12}, 1.0)
	var de: Vector2 = [Vector2(1.9, 3.4), Vector2(1.7, 2.2), Vector2(1.5, 1.7)][i]
	j.colocar(c.x + de.x, c.y + de.y, dee.cabeza.global_position)
	j.congelar(false)
	await esperar(2.0)
	await ui.fundir(0.0, 0.5)
	var pasos: Array = ["llamarla", "sacudirla", "sentarla"].slice(0, i + 1)
	for k in pasos.size():
		await esperar_uso(dee.cabeza.global_position + Vector3(0, 0.05, 0.12), Textos.ui(pasos[k]), 2.5, 30.0)
		await _intentar(pasos[k], k == pasos.size() - 1)
	await _la_hora(i)


func _intentar(que: String, sirve: bool) -> void:
	j.congelar()
	var cab := dee.cabeza.global_position
	if que == "llamarla":
		j.bajar_ojos(1.15, 0.9)
		await j.mirar_a(cab, 0.9)
		await esperar(1.6)
	else:
		j.fov = 58.0
		j.deslizar(cab.x + 0.80, cab.z + 0.55, 0.8)
		j.bajar_ojos(0.86, 0.8)
		await j.mirar_a(cab + Vector3(0, -0.02, 0.05), 0.8)
	if que == "sacudirla":
		var b := dee.basis
		for k in 4:
			Sonido.efecto("tela", 0.30, cab)
			var tw := create_tween().set_trans(Tween.TRANS_SINE)
			tw.tween_property(dee, "basis", b * Basis(Vector3.BACK, 0.055), 0.13)
			tw.tween_property(dee, "basis", b * Basis(Vector3.BACK, -0.03), 0.16)
			tw.tween_property(dee, "basis", b, 0.14)
			await tw.finished
		await esperar(1.0)
	elif que == "sentarla":
		await j.parpadear(1.0, 0.18)
		Sonido.efecto("tela", 0.5, cab)
		dee.poner_pose("codo")       # solo llega a apoyar un codo: nunca se levanta
		if dee.cuerpos["codo"].find_child("cobija", true, false) == null:
			dee.cuerpos["codo"].add_child(Materiales.modelo("cobija_codo"))
		if is_instance_valid(_hebras):      # los hilos se despegan de a uno
			_hebras.visible = false
			for k in 5:
				Sonido.efecto("cinta_%d" % randi_range(1, 4), 0.5, cab, 0.1)
		dee.respirar(0.006)
		await esperar(0.35)
		await j.parpadear(0.0, 0.25)
		await j.mirar_a(dee.cabeza.global_position, 0.5)
		await esperar(0.6)
	if not sirve:
		j.congelar(false)


func _la_hora(i: int) -> void:
	if i == 0:
		var cab := dee.cabeza.global_position
		j.deslizar(cab.x + 0.95, cab.z + 0.75, 1.0)
		await j.mirar_a(cab, 1.0)
	Sonido.efecto("respiro", 0.35, dee.cabeza.global_position)
	dee.cara("susto")
	await esperar(0.9)
	dee.girar_cabeza(-10, 12)
	await ui.decir("e9_quehora")
	await ui.elegir("e9_todavia")
	await esperar(0.5)
	dee.cara("sonrisa")
	await ui.decir("e9_quebueno")
	await esperar(0.4)
	if dee.pose == "codo":
		await j.parpadear(1.0, 0.2)
		dee.poner_pose("arropada")
		if is_instance_valid(_hebras):
			_hebras.visible = true
		Sonido.efecto("musgo", 0.4)
		await esperar(0.25)
		dee.cara("dormida")
		await j.parpadear(0.0, 0.25)
	dee.girar_cabeza(0, 0)
	dee.cara("dormida")
	await esperar(1.5)
	ui.velo.color.a = 1.0
	j.bajar_ojos(Jugador.OJOS, 0.1)
	j.fov = 66.0


# ------------------------------------------------------------ la ladera
func _armar_ladera() -> void:
	dir.mudar("ladera")
	Reloj.poner(12, 5)
	for h in [_hebras, _cama]:
		if is_instance_valid(h):
			h.queue_free()
	for h in get_children():
		if h is Contorno or h is Actor:
			h.queue_free()
	hilera = contorno(mundo.UNA.x, mundo.UNA.y)
	hilera.trazar(mundo.hilera(), 2.5, 5, 2, 0.16)
	dee = actor("dee", "pijama_pie", 1.55, 9.3, deg_to_rad(8), "neutra")
	# los que siguen despiertos, con cajas y en pijama
	for g in [["enorme", "palpa", Vector2(-3.4, -8.4), 215.0], ["hamaca", "mira_abajo", Vector2(4.6, -7.2), 60.0], ["muchacho", "roba", Vector2(-4.6, -3.6), 250.0]]:
		gente.append(actor(g[0], g[1], g[2].x, g[2].y, deg_to_rad(g[3])))
	for w in [["senora", [Vector2(-5.4, -1.0), Vector2(-3.0, 5.0), Vector2(2.8, 11.0), Vector2(-3.4, 5.6)]], ["flaco", [Vector2(5.4, -0.6), Vector2(6.0, 5.4), Vector2(4.0, 10.8), Vector2(6.6, 4.6)]]]:
		var pts: Array[Vector3] = []
		for q in w[1]:
			pts.append(suelo(q.x, q.y))
		var a := actor(w[0], "camina_a", w[1][0].x, w[1][0].y)
		a.pasear(pts, ["camina_a", "camina_b"], 0.7)
		gente.append(a)
	for q in [Vector2(-5.0, -8.6), Vector2(5.8, -6.4), Vector2(-5.8, -2.4), Vector2(1.4, 0.2), Vector2(3.6, 11.2)]:
		var k := Materiales.pieza("cajas", "caja")
		poner(k, q.x, q.y, q.x)
		cajas.append(k)


func _ladera() -> void:
	_armar_ladera()
	Sonido.escenario({"viento": 0.42, "pajaros": 0.12}, 1.0)
	j.colocar(0.5, 10.2, suelo(0.0, -4.0, 0.2))
	j.congelar(false)
	j.puede_mirar = true
	await esperar(1.6)
	await ui.fundir(0.0, 1.6)
	await esperar(3.4)
	Sonido.efecto("bostezo", 0.35, dee.cabeza.global_position)
	await ui.decir("e9_una")
	dee.cara("dormida")
	dee.girar_cabeza(0, -8)
	await _cosechar()
	await _pago()


const META := 150
func _cosechar() -> void:
	ui.avisar(Textos.ui("cosechar"))
	j.captura_arrastre = false
	var cortados := 0
	var espera := 0.0
	var ini := hilera.quedan()
	var ayuda := 0.0
	var pts: PackedVector2Array = mundo.hilera()
	var piensa := 0.0
	var va := 0.0          # por dónde camina el autopiloto
	var tarde := 0.0       # la tarde también se va sola: nadie se queda atrapado en la ladera
	while cortados < META and tarde < 250.0:
		var dt := await cuadro()
		tarde += dt
		espera -= dt
		if j.arrastrando and espera <= 0.0:
			var q := _suelo_mirado(3.4)
			if hilera.cortar_uno(q, 0.65):
				cortados += 1
				espera = 0.20
				if cortados % 3 == 1:
					Sonido.efecto("corte", 0.35)
				if cortados % 12 == 0:
					Sonido.efecto("canasta", 0.3)
				if cortados == 8:
					ui.avisar("")
				_llenar(cortados)
		var p := maxf(float(cortados) / META, tarde / 250.0)
		# la tarde se va con la cosecha; los demás también cosechan alrededor
		mundo.mezclar_luz("mediodia", "ocaso", smoothstep(0.15, 1.0, p))
		Reloj.hora = lerpf(12 * 3600.0 + 300.0, 18 * 3600.0 + 50 * 60.0, p)
		ayuda += dt
		if ayuda > 0.5:
			ayuda = 0.0
			for i in 3:
				hilera.cortar_cerca(gente[i].global_position, 1.0 + 2.6 * p)
		if hilera.quedan() < ini * 0.08:
			break
		piensa -= dt
		if dir.piloto and piensa <= 0.0:
			piensa = 0.4
			va += 0.4 * 0.030
			var u: Vector2 = pts[int(fposmod(0.62 + va, 1.0) * (pts.size() - 1))] + mundo.UNA
			for k in 40:          # el que quede más cerca
				var w: Vector2 = pts[int(fposmod(0.62 + va + k * 0.012, 1.0) * (pts.size() - 1))] + mundo.UNA
				if hilera.puntos.any(func(h): return not h.cortado and Vector2(h.pos.x + mundo.UNA.x - w.x, h.pos.z + mundo.UNA.y - w.y).length() < 0.4):
					u = w
					break
			var m := suelo(u.x, u.y)
			piloto_mira = m
			piloto_arrastra = Vector2(0.01, 0)
			var lejos := Vector2(j.position.x - u.x, j.position.z - u.y)
			piloto_ruta.clear()
			if lejos.length() > 1.6:
				var d := lejos.normalized() * 1.2
				piloto_ruta.append(suelo(u.x + d.x, u.y + d.y))
	piloto_mira = null
	piloto_arrastra = Vector2.ZERO
	piloto_ruta.clear()
	ui.avisar("")
	Sonido.efecto("caja", 0.6)
	await esperar(1.2)
	await ui.fundir(1.0, 1.4)


func _suelo_mirado(alcance: float) -> Vector3:
	var o := j.cam.global_position
	var f := -j.cam.global_basis.z
	var t := 0.6
	while t < alcance:
		var p := o + f * t
		if p.y <= mundo.altura(p.x, p.z) + 0.06:
			return p
		t += 0.12
	return o + f * alcance


## Los hongos se amontonan en las cajas.
var _en_caja := 0
func _llenar(n: int) -> void:
	if n % 2:
		return
	var c := cajas[(n / 34) % cajas.size()]
	var h := MeshInstance3D.new()
	h.mesh = Contorno.mallas()[n % 3]
	h.material_override = Contorno.material_hongo()
	c.add_child(h)
	var a := n * 2.4
	h.scale = Vector3.ONE * 1.7
	h.position = Vector3(cos(a) * 0.15 * sqrt(fmod(n * 0.37, 1.0)), 0.06 + 0.12 * float(n % 34) / 34.0, sin(a) * 0.10)
	h.rotation = Vector3(1.0 + 0.5 * sin(a), a, 0.4)


## La camioneta de Lyle, llena hasta el techo.
func _cargar_camioneta() -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = Contorno.mallas()[0]
	var r := RandomNumberGenerator.new()
	r.seed = 9
	mm.instance_count = 620
	for i in mm.instance_count:
		var u := Vector2(r.randf_range(-1, 1), r.randf_range(-1, 1))
		var alto := 0.98 * (1.0 - 0.55 * pow(absf(u.x), 2.4)) * (1.0 - 0.45 * pow(absf(u.y), 3.0))
		var p := Vector3(u.x * 0.80, 0.80 + alto * (1.0 if r.randf() < 0.85 else r.randf()), 1.38 + u.y * 0.94)
		mm.set_instance_transform(i, Transform3D(Basis.from_euler(Vector3(r.randf_range(-1.4, 1.4), r.randf() * TAU, r.randf_range(-0.8, 0.8))).scaled(Vector3.ONE * r.randf_range(1.9, 2.9)), p))
	_pila = MultiMeshInstance3D.new()
	_pila.multimesh = mm
	_pila.material_override = Contorno.material_hongo()
	var base := MeshInstance3D.new()        # para que no se vea el fondo entre hongo y hongo
	var e := SphereMesh.new()
	e.radius = 0.8
	e.height = 1.6
	e.radial_segments = 12
	e.rings = 6
	base.mesh = e
	base.material_override = Materiales.crear("almohada", {"tinte": Color(0.44, 0.41, 0.36)})
	mundo.camioneta.add_child(_pila)
	_pila.add_child(base)
	base.position = Vector3(0, 0.80, 1.38)
	base.scale = Vector3(0.95, 1.05, 1.08)
	tree_exiting.connect(_pila.queue_free)


func _armar_pago() -> void:
	hilera.cortar_todo()
	_cargar_camioneta()
	mundo.luz("ocaso")
	Reloj.poner(18, 52)
	for a in gente:
		a.queue_free()
	gente.clear()
	for c in cajas:
		c.queue_free()
	cajas.clear()
	var c: Node3D = mundo.camioneta
	var l := c.to_global(Vector3(LADO * 1.45, 0, 0.55))
	lyle = actor("lyle", "de_pie", l.x, l.z, 0.0, "seria")
	# mira al cerro, no a quien le vende
	lyle.rotation.y = atan2(l.x - CERRO.x, l.z - CERRO.z)
	var d := c.to_global(Vector3(LADO * 1.35, 0, 2.55))
	dee.position = suelo(d.x, d.z)
	dee.rotation.y = lyle.rotation.y - 0.7
	dee.cara("dormida")


func _pago() -> void:
	_armar_pago()
	Sonido.escenario({"viento": 0.30, "grillos": 0.16}, 1.5)
	_frente()
	await esperar(0.8)
	await ui.fundir(0.0, 1.4)
	await esperar_uso(lyle.global_position + Vector3(0, 1.35, 0), Textos.ui("hablar"), 2.2, 28.0)
	j.congelar()
	await j.mirar_a(lyle.global_position + Vector3(0, 1.30, 0), 0.7)
	# paga sin contar: un fajo, de una vez
	await j.parpadear(1.0, 0.12)
	lyle.poner_pose("cuenta")
	var fajo := Materiales.pieza("cocina", "billetes")
	lyle.colgar("agarre_i", fajo, Transform3D(Basis.from_euler(Vector3(0, 0, PI / 2)).scaled(Vector3.ONE * 1.5), Vector3(0.02, 0, 0)))
	await j.parpadear(0.0, 0.15)
	Sonido.efecto("papel", 0.5, lyle.cabeza.global_position)
	await esperar(1.3)
	await j.parpadear(1.0, 0.12)
	lyle.soltar("agarre_i")
	lyle.poner_pose("de_pie")
	Sonido.efecto("billete", 0.5)
	await j.parpadear(0.0, 0.15)
	dir.datos["vendido"] = int(dir.datos.get("vendido", 0)) + 620
	await esperar(1.2)
	lyle.girar_cabeza(10, 6)
	await ui.decir("e9_donde", 2.6)
	# la mirada de quien juega va sola hacia donde mira Lyle
	j.fov = 40.0
	await j.mirar_a(CERRO, 3.0)
	await esperar(3.2)
	await ui.fundir(1.0, 1.8)


func _frente() -> void:
	var o: Vector3 = mundo.camioneta.to_global(Vector3(LADO * 4.3, 0, 1.0))
	j.colocar(o.x, o.z, mundo.camioneta.to_global(Vector3(LADO * 0.9, 1.35, 0.95)))


func plano(n: int) -> void:
	if dir.args.has("pago"):
		_armar_ladera()
		_armar_pago()
		_frente()
	elif n == 13:
		_armar_claro(int(dir.args.get("manana", "2")))
		var cab := dee.cabeza.global_position
		j.colocar(cab.x + 0.95, cab.z + 0.30, cab + Vector3(-0.06, -0.02, 0.16), 0.74)
		j.fov = 46.0
		j.cam.fov = 46.0
	else:
		_armar_ladera()
		dee.visible = false
		j.colocar(0.6, 7.2, suelo(0.0, -5.0, 0.2))
