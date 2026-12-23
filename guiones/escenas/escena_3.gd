extends Escena
## Tiene hombros. La regla, por primera vez: el contorno del propio jugador.

const POSES := ["jugador_lado", "jugador_boca_arriba", "jugador_brazo"]
const CLAVES := ["de_lado", "boca_arriba", "brazo"]
var lluvia: GPUParticles3D
var plastico: Node3D
var cont: Contorno
var elegida := 2
var cesta: Node3D
var cama: Vector2
var p: Puesto
var _brazo: Node3D


func preparar() -> void:
	mundo.luz("lluvia")
	mundo.carpa.visible = true
	mundo.luz_farol.visible = false
	Reloj.poner(22, 40)
	cama = mundo.CAMA
	plastico = Materiales.pieza("telas", "plastico")
	poner(plastico, cama.x, cama.y, PI / 2 + 0.06, 0.0)
	plastico.scale = Vector3(1.0, 0.45, 1.0)
	_llover()


func _llover() -> void:
	lluvia = GPUParticles3D.new()
	lluvia.amount = 1400
	lluvia.lifetime = 0.75
	lluvia.preprocess = 1.0
	lluvia.visibility_aabb = AABB(Vector3(-12, -10, -12), Vector3(24, 20, 24))
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(9, 0.5, 9)
	m.direction = Vector3(0.05, -1, 0)
	m.spread = 1.0
	m.initial_velocity_min = 10.0
	m.initial_velocity_max = 12.0
	m.gravity = Vector3(0, -6, 0)
	lluvia.process_material = m
	var q := QuadMesh.new()
	q.size = Vector2(0.006, 0.30)
	lluvia.draw_pass_1 = q
	var mt := StandardMaterial3D.new()
	mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mt.albedo_color = Color(0.42, 0.48, 0.56, 0.22)
	mt.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	lluvia.material_override = mt
	j.add_child(lluvia)
	lluvia.position = Vector3(0, 7.5, 0)


func _exit_tree() -> void:
	for n in [lluvia, _brazo, _claridad]:
		if is_instance_valid(n):
			n.queue_free()


func jugar() -> void:
	await _acostarse()
	await _amanecer()
	await _cosecha()
	await _venta()
	await _desde_arriba()


# ------------------------------------------------------------ noche: llueve
func _acostarse() -> void:
	Sonido.escenario({"lluvia": 0.6, "lluvia_plastico": 0.35, "viento": 0.25}, 1.5)
	j.colocar(5.9, -0.2, suelo(5.4, -2.0, 0.5))
	j.encender(true, false)
	ui.mirilla(true)
	await ui.fundir(0.0, 1.8)
	piloto_ruta = [suelo(7.6, -1.6), suelo(8.6, -3.4)]
	await esperar_uso(suelo(cama.x, cama.y, 0.15), Textos.ui("acostarse"), 2.0, 30.0)
	# tumbado: el ratón acomoda el cuerpo y la cámara
	j.congelar()
	j.encender(false)
	j.puede_linterna = false
	Sonido.efecto("tela", 0.5)
	await j.parpadear(1.0, 0.35)
	j.colocar(cama.x - 0.35, cama.y, suelo(cama.x + 1.0, cama.y, 0.5), 0.26)
	j.yaw = 0.0
	_tumbarse()
	Sonido.escenario({"lluvia": 0.42, "lluvia_plastico": 0.7}, 0.6)
	j.parpadear(0.0, 0.8)
	var x := 0.62
	ui.mostrar_opciones([Textos.ui("dormir")], false)
	var listo := [false]
	ui.elegido.connect(func(_i): listo[0] = true, CONNECT_ONE_SHOT)
	j.captura_arrastre = false
	j.puede_mirar = false
	var gx := 0.0
	var pose_t := 0.0
	while not listo[0]:
		var dt := await cuadro()
		pose_t += dt
		gx += j._giro_pend.x * 0.55
		j._giro_pend = Vector2.ZERO
		x = clampf(0.62 + gx, 0.0, 1.0)
		if dir.piloto:
			x = 0.9
		var e := 0 if x < 0.36 else (1 if x < 0.68 else 2)
		if e != elegida:
			elegida = e
			Sonido.efecto("tela", 0.35)
		ui.quien.visible = false
		ui.poner_linea("", Textos.ui(CLAVES[elegida]))
		ui.avisar(Textos.ui("postura"))
		_mirar_tumbado(dt)
	ui.ocultar_opciones()
	ui.poner_linea("", "")
	ui.avisar("")
	dir.datos.postura = POSES[elegida]
	await j.parpadear(1.0, 2.4)
	ui.velo.color.a = 1.0
	await _alguien_lo_acomoda()
	_brazo.visible = false
	_claridad.visible = false


## A oscuras: alguien descalzo viene, se detiene, sube el plástico y lo acomoda. Se va.
func _alguien_lo_acomoda() -> void:
	var o := j.global_position + Vector3(0, 0.3, 0)
	Sonido.escenario({"lluvia": 0.20, "lluvia_plastico": 0.42}, 2.5)
	await esperar(2.6)
	for i in 6:
		Sonido.efecto("descalzo_%d" % (i % 4 + 1), 0.55, o + Vector3(0.6, 0, 4.4 - 0.72 * i), 0.04)
		await esperar(0.72)
	await esperar(1.7)
	Sonido.efecto("plastico", 0.42, o + Vector3(0.5, 0, 0), 0.0)
	await esperar(1.5)
	Sonido.efecto("golpe_sordo", 0.14, null, 0.0)
	await esperar(0.36)
	Sonido.efecto("golpe_sordo", 0.10, null, 0.0)
	await esperar(1.5)
	for i in 3:
		Sonido.efecto("descalzo_%d" % (i + 1), 0.40 - 0.1 * i, o + Vector3(0.6, 0, 1.2 + 0.9 * i), 0.04)
		await esperar(0.75)
	Sonido.callar_ambientes(1.4)
	await esperar(1.5)


var _claridad: OmniLight3D
func _tumbarse() -> void:
	_brazo = Materiales.modelo("mano_apoyada_d")
	j.cam.add_child(_brazo)
	_brazo.visible = false
	# lo justo para verse la mano y las ramas de cerca bajo la lluvia
	_claridad = OmniLight3D.new()
	_claridad.light_color = Color(0.56, 0.68, 0.92)
	_claridad.light_energy = 0.75
	_claridad.omni_range = 3.0
	_claridad.position = Vector3(-0.35, 0.10, 0.25)
	j.cam.add_child(_claridad)


var _rol := 0.0
func _mirar_tumbado(dt: float) -> void:
	# de lado: mejilla al suelo y el bosque torcido; boca arriba: copas y lluvia; brazo: la mano cruza arriba
	var meta_rol: float = [deg_to_rad(74), 0.0, deg_to_rad(-9)][elegida]
	var meta_pitch: float = [0.06, 1.36, 1.22][elegida]
	var k := 1.0 - exp(-dt * 3.0)
	_rol = lerpf(_rol, meta_rol, k)
	j.pitch = lerpf(j.pitch, meta_pitch, k)
	j.cam.rotation = Vector3(j.pitch, j.yaw, _rol)
	_brazo.visible = elegida == 2
	# cruza por delante de los ojos, la palma hacia la cara
	_brazo.position = _brazo.position.lerp(Vector3(0.07, 0.115, -0.44), k)
	_brazo.basis = Basis(Vector3.BACK, 0.22) * Basis(Vector3.RIGHT, -1.15) * Basis(Vector3.UP, 1.35)


# ------------------------------------------------------------ amanece: de espaldas
func _amanecer() -> void:
	lluvia.emitting = false
	lluvia.visible = false
	mundo.luz("amanecer")
	Reloj.poner(6, 12)
	plastico.scale = Vector3(1.0, 1.25, 1.0)       # algo lo levanta por debajo
	j.parpado(0.0)
	j.congelar(false)
	j.puede_linterna = true
	_rol = 0.0
	j.colocar(cama.x - 1.6, cama.y + 1.3, suelo(cama.x - 8.0, cama.y + 9.0, 1.4))
	Sonido.escenario({"pajaros": 0.4, "viento": 0.35, "gotas": 0.35}, 1.5)
	await ui.fundir(0.0, 1.6)
	var ini := j.position
	var t := 0.0
	piloto_ruta = [suelo(3.6, -0.4), suelo(1.0, 1.0)]
	while t < 14.0 and j.position.distance_to(ini) < 5.0:
		t += await cuadro()
	piloto_ruta.clear()
	await ui.fundir(1.0, 1.0)
	await esperar(0.6)


# ------------------------------------------------------------ tarde: hay hongos
func _cosecha() -> void:
	mundo.luz("tarde_gris")
	Reloj.poner(16, 30)
	Sonido.escenario({"viento": 0.4, "pajaros": 0.25}, 1.2)
	plastico.scale = Vector3(1.0, 1.7, 1.0)
	j.colocar(4.6, -0.6, suelo(cama.x, cama.y, 0.2))
	cont = contorno(cama.x, cama.y, PI / 2)
	cont.mostrar(dir.datos.postura)
	cont.visible = false
	await ui.fundir(0.0, 1.2)
	piloto_ruta = [suelo(7.6, -3.2)]
	await esperar_uso(suelo(cama.x, cama.y, 0.12), Textos.ui("plastico"), 2.1, 34.0)
	cont.visible = true
	Sonido.efecto("plastico", 0.7)
	var lado := 1.0
	var tw := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.set_parallel()
	tw.tween_property(plastico, "position", plastico.position + Vector3(-1.9, 0.5, 1.7) * lado, 0.75)
	tw.tween_property(plastico, "scale", Vector3(0.45, 3.2, 0.5), 0.75)
	tw.tween_property(plastico, "rotation:y", plastico.rotation.y + 0.9, 0.75)
	await tw.finished
	plastico.position = suelo(cama.x - 2.0, cama.y + 1.9)
	plastico.scale = Vector3(0.42, 1.6, 0.42)
	await esperar(1.0)
	await esperar_uso(suelo(cama.x, cama.y, 0.05), Textos.ui("oler"), 2.2, 40.0)
	Sonido.efecto("olfato", 0.35)
	await j.bajar_ojos(0.8, 0.6)
	await ui.nota(Textos.d.olor.blanco, 2.6)
	j.bajar_ojos(1.15, 0.6)
	# cortarlos: se corta donde uno mira, manteniendo el clic
	cesta = canasta(cama.x - 1.0, cama.y + 1.1)
	ui.avisar(Textos.ui("cortar_blancos"))
	j.puede_usar = false
	var total := cont.puntos.size()
	var espera := 0.0
	var en_cesta := 0
	var t := 0.0
	while cont.quedan() > total * 0.12:
		var dt := await cuadro()
		espera -= dt
		t += dt
		ui.avisar(Textos.ui("cortar_blancos"))
		if dir.piloto:
			var q: Array = cont.puntos.filter(func(h): return not h.cortado)
			if not q.is_empty():
				piloto_mira = cont.to_global(q[0].pos)
			piloto_arrastra = Vector2(1, 0) if espera <= 0.0 else Vector2.ZERO
			if piloto_ruta.is_empty() and Vector2(j.position.x - cama.x, j.position.z - cama.y).length() > 2.0:
				piloto_ruta = [suelo(cama.x - 0.8, cama.y + 1.2)]
		if j.arrastrando and espera <= 0.0:
			var m := j.punto_mirado(cont.global_position.y)
			if m.distance_to(j.position) > 3.2:
				continue
			var n := cont.cortar_cerca(m, 0.21)
			if n > 0:
				espera = 0.20
				Sonido.efecto("corte", 0.45)
				for i in mini(n, 2):
					if en_cesta < 26:
						echar(cesta, "blanco")
						en_cesta += 1
	piloto_mira = null
	piloto_arrastra = Vector2.ZERO
	piloto_ruta.clear()
	j.puede_usar = true
	cont.cortar_todo()
	Sonido.efecto("corte", 0.35)
	ui.avisar("")
	dir.datos.blancos = total
	j.bajar_ojos(Jugador.OJOS, 0.7)
	await esperar(1.6)
	await ui.fundir(1.0, 1.2)


# ------------------------------------------------------------ el puesto: Lyle no los toca
func _venta() -> void:
	cont.visible = false
	plastico.visible = false
	cesta.visible = false
	dir.mudar("campamento")
	mundo.luz("anochecer")
	Reloj.poner(19, 40)
	p = Puesto.crear(self)
	p.cambia = false
	var u: Vector2 = mundo.PUESTO
	var c := Materiales.pieza("cocina", "canasta")
	mundo.mesa.add_child(c)
	c.position = Vector3(-0.27, 0.816, 0.12)
	for i in 24:
		echar(c, "blanco")
	Sonido.escenario({"lampara": 0.4, "grillos": 0.35, "viento": 0.2}, 1.2)
	j.colocar(u.x + 0.1, u.y + 1.55, p.punto_balanza())
	await ui.fundir(0.0, 1.2)
	p.lyle.girar_cabeza(14, -16)
	await esperar(0.8)
	await ui.decir("e3_ponlos")
	await esperar_uso(p.punto_balanza(), Textos.ui("poner"), 1.9, 30.0)
	c.queue_free()
	for i in 22:
		p.poner_hongo("blanco", true)
		await esperar(0.05)
	await esperar(1.1)
	# el peso, la carretera a un lado, la carretera al otro
	p.lyle.girar_cabeza(-6, -16)
	await esperar(1.0)
	p.lyle.girar_cabeza(72, 2)
	await esperar(1.3)
	p.lyle.girar_cabeza(-72, 2)
	await esperar(1.4)
	p.lyle.girar_cabeza(0, -14)
	await esperar(0.4)
	_contar()
	await esperar(0.7)
	await ui.decir("e3_donde", 2.2)
	await ui.elegir("e3_donde")
	await esperar(1.7)
	contando = false
	p.dejar_billetes(9)
	await esperar(1.0)
	await ui.fundir(1.0, 1.2)
	p.queue_free()


var contando := true
func _contar() -> void:
	contando = true
	await p.pagar(4)
	while contando:
		Sonido.efecto("billete", 0.4, p.lyle.global_position + Vector3(0, 1.2, 0))
		await esperar(0.19)


# ------------------------------------------------------------ noche: desde arriba tiene hombros
func _desde_arriba() -> void:
	dir.mudar("bosque")
	_noche_tronco()
	Sonido.escenario({"gotas": 0.4, "viento": 0.22}, 1.5)
	j.colocar(cama.x - 3.4, cama.y + 3.2, suelo(cama.x, cama.y, 0.3))
	j.encender(true, false)
	await ui.fundir(0.0, 1.8)
	var t2: Vector2 = mundo.TRONCO
	piloto_ruta = [suelo(cama.x + 1.6, cama.y + 1.6), suelo(t2.x + 2.35, t2.y + 1.5), suelo(t2.x + 2.05, t2.y + 0.55), suelo(t2.x + 1.4, t2.y), suelo(t2.x + 0.2, t2.y)]
	var arriba := 0.0
	var visto := false
	# se sube caminando por el tocón; quien no lo encuentre puede pedirlo desde la cama
	var sube := Interactivo.crear(self, suelo(t2.x + 0.5, t2.y + 0.45, 0.85), Textos.ui("subir"), 2.0, 24.0)
	sube.usado.connect(_subir.bind(t2))
	if dir.args.has("subir"):
		piloto_ruta = [suelo(cama.x + 1.6, cama.y + 0.3)]
	var dicho := false
	var pies_: Quien = null
	var cerca := 0.0
	while true:
		var dt := await cuadro()
		var alto := j.position.y > mundo.altura(j.position.x, j.position.z) + 0.8
		sube.activo = not alto and j.puede_caminar
		piloto_meta = sube if dir.args.has("subir") and piloto_ruta.is_empty() and not alto else null
		if piloto_ruta.is_empty() and piloto_meta == null:
			piloto_mira = suelo(cama.x, cama.y)
		j.fov = 66.0
		if alto:
			var m := j.punto_mirado(cont.global_position.y)
			if Vector2(m.x - cama.x, m.z - cama.y).length() < 1.3:
				arriba += dt
				j.fov = 50.0
				if not visto:
					visto = true
					Sonido.escenario({"gotas": 0.25}, 2.5)
		if arriba > 1.8 and not dicho:
			dicho = true
			ui.nota(Textos.d.olor.talla, 3.0)
		# dos pies descalzos llegan al borde y se detienen ahí, con las puntas hacia adentro
		if arriba > 4.6 and pies_ == null and cerca == 0.0:
			pies_ = quien_en(cama.x + 0.35, cama.y + 3.9)
			pies_.callar()
			pies_.oido = 0.0
			pies_.andar = 0.85
			pies_.rondar([suelo(cama.x + 0.05, cama.y + 1.02)] as Array[Vector3], {0: 99.0})
			Sonido.escenario({}, 1.0)
		if pies_:
			if pies_.estado == Quien.TAPA:
				pies_.estado = Quien.FIJO
				pies_.poner_pose("parado")
			if pies_.estado == Quien.FIJO:
				pies_.mirar_hacia(suelo(cama.x, cama.y), dt)
				cerca += dt
			var subio := Vector2(pies_.position.x - j.position.x, pies_.position.z - j.position.z).length() < 6.0 and j.pitch > -0.36
			if cerca > 3.2 or subio or not alto:
				pies_ = await _se_apaga(pies_)
				cerca = 99.0
		if cerca > 50.0:       # se queda el tiempo que quiera; para irse basta con bajar
			if not alto or dir.piloto:
				break
	piloto_mira = null
	await esperar(0.8)
	await ui.fundir(1.0, 2.0)


## Justo cuando se le iba a ver la cara falla la linterna. Al volver no hay nadie.
func _se_apaga(q: Quien) -> Quien:
	Sonido.efecto("clic", 0.35, null, 0.0)
	j.encender(false, false)
	j.puede_linterna = false
	await esperar(0.12)
	j.encender(true, false)
	await esperar(0.10)
	j.encender(false, false)
	susto("golpe_sordo", 0.7)
	q.queue_free()
	await esperar(1.5)
	Sonido.efecto("linterna", 0.4, null, 0.0)
	j.encender(true, false)
	j.puede_linterna = true
	Sonido.escenario({"gotas": 0.25}, 3.0)
	return null


func _subir(t2: Vector2) -> void:
	j.congelar()
	Sonido.efecto("tela", 0.4)
	await j.deslizar(t2.x + 2.05, t2.y + 0.62, 1.3)
	await j.deslizar(t2.x + 1.3, t2.y, 0.8)
	await j.deslizar(t2.x + 0.3, t2.y, 0.9)
	await j.mirar_a(suelo(cama.x, cama.y), 0.9)
	j.congelar(false)


func _noche_tronco() -> void:
	mundo.luz("noche")
	mundo.luz_farol.visible = false
	mundo.carpa.visible = true
	Reloj.poner(21, 50)
	if is_instance_valid(cont):
		cont.visible = true
	plastico.visible = false


func plano(_n: int) -> void:
	if dir.args.has("tumbado"):       # para mirar las tres posturas sin jugar: --captura=4 --tumbado=0|1|2
		j.colocar(cama.x - 0.35, cama.y, suelo(cama.x + 1.0, cama.y, 0.5), 0.26)
		j.yaw = 0.0
		_tumbarse()
		elegida = int(dir.args.tumbado)
		ui.mostrar_opciones([Textos.ui("dormir")], false)
		ui.quien.visible = false
		ui.poner_linea("", Textos.ui(CLAVES[elegida]))
		j.set_process(false)
		for i in 60:
			_mirar_tumbado(0.1)
		return
	lluvia.visible = false
	cont = contorno(cama.x, cama.y, PI / 2)
	cont.mostrar(dir.args.get("postura", "jugador_brazo"))
	if not dir.args.has("enteros"):
		cont.cortar_todo()
	_noche_tronco()
	if dir.args.has("pies"):
		var q := quien_en(cama.x + 0.05, cama.y + 1.02)
		q.mirar_hacia(suelo(cama.x, cama.y), 10.0)
	var t2: Vector2 = mundo.TRONCO
	j.colocar(t2.x + 0.15, t2.y, suelo(cama.x, cama.y))
	j.position.y = mundo.pisar(t2.x + 0.15, t2.y, 2.0)
	j.encarar(suelo(cama.x - 0.05, cama.y - 0.05))
	j.fov = 50.0
	j.cam.fov = 50.0
	j.encender(true, false)
