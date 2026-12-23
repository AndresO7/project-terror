extends Escena
## Pijamas. Todavía da un poco de risa; menos de la que debería. Dee presta la cámara.

var gente: Array[Actor] = []
var lyle: Actor
var dee: Actor
var vistos := {}
var ocupado := false
var hamaca: Node3D
var senora: Actor
var tocon: Node3D
var camara: Node3D
const DEE := Vector2(-1.5, 1.9)


func _init() -> void:
	conjunto = "campamento"


func preparar() -> void:
	mundo.mezclar_luz("atardecer", "anochecer", 0.30)
	mundo.fuego(0.9)
	mundo.escribir("\n".join(PackedStringArray(Textos.d.carton.categorias)), 86)
	mundo.luz_gas.visible = true
	Reloj.poner(18, 10)
	# Lyle al volante, con el cinturón puesto
	lyle = actor("lyle", "volante", 0, 0)
	lyle.reparent(mundo.camioneta)
	lyle.transform = Transform3D(Basis.IDENTITY, Vector3(-0.40, 0.955, 0.10))
	# el hombre enorme prueba el suelo como quien compra un colchón
	var g := actor("enorme", "palpa", 3.3, -2.5, deg_to_rad(150))
	g.set_meta("clave", "enorme")
	gente.append(g)
	_con_almohada(g)
	# el de la hamaca
	hamaca = Materiales.pieza("telas", "hamaca")
	poner(hamaca, -5.2, 6.8, deg_to_rad(15))
	hamaca.scale = Vector3(1.0, 0.85, 1.0)
	var cu := Materiales.pieza("telas", "cuerdas")
	poner(cu, -5.2, 6.8, deg_to_rad(15))
	cu.scale = Vector3(1.0, 0.85, 1.0)
	var h := actor("hamaca", "mira_abajo", -5.35, 5.55, deg_to_rad(8))
	gente.append(h)
	# contornos a la vista: dan risa y enseñan la regla
	contorno(-3.4, -3.2, deg_to_rad(-30)).mostrar("matrimonial", 1.0, 3)
	contorno(4.6, 6.1, deg_to_rad(70)).mostrar("borroso", 1.0, 5)
	contorno(-7.0, 0.9, deg_to_rad(200)).mostrar("jugador_boca_arriba", 1.02, 9)
	# los que ya están: bultos tapados hasta la oreja, que respiran a la vez
	for w in [["flaco", -4.5, 0.4, 24.0], ["barbudo", 4.3, 0.1, -62.0]]:
		tapado(w[0], w[1], w[2], deg_to_rad(w[3]))
	# la de los ruleros no busca dónde dormir
	senora = actor("senora", "camina_a", -3.6, 3.2, deg_to_rad(9), "seria")
	gente.append(senora)
	var mu := actor("muchacho", "parado", 5.4, -1.2, deg_to_rad(-5))
	_con_almohada(mu)
	gente.append(mu)
	# la cámara, en un tocón al lado de donde Dee va a pararse
	tocon = Materiales.pieza("plantas", "tocon")
	poner(tocon, DEE.x + 0.95, DEE.y + 0.55, 0.7, -0.12)
	mundo.obstaculos.append(Vector3(tocon.position.x, tocon.position.z, 0.34))
	camara = Materiales.modelo("camara")
	add_child(camara)
	camara.position = tocon.position + Vector3(0, 0.46, 0)
	camara.rotation.y = deg_to_rad(28)


func _con_almohada(a: Actor) -> void:
	var al := Materiales.pieza("cocina", "almohada")
	if a.pose in ["parado", "camina_a", "camina_b"]:
		a.colgar("almohada", al, Transform3D(Basis.from_scale(Vector3(0.80, 0.95, 0.85)), Vector3.ZERO))
	else:
		add_child(al)
		al.position = suelo(a.position.x + 0.9, a.position.z + 0.5)
		al.rotation.y = 1.0


func jugar() -> void:
	Sonido.escenario({"grillos": 0.25, "fogata": 0.3, "viento": 0.25, "murmullo": 0.35}, 1.5)
	j.colocar(0.9, 7.6, suelo(-0.4, -1.0, 1.0))
	ui.mirilla(true)
	await ui.fundir(0.0, 1.6)
	_toser()
	var puntos: Array[Interactivo] = []
	for d in [["senora", senora.global_position + Vector3(0, 1.35, 0), 2.3], ["enorme", suelo(3.3, -2.5, 0.8), 2.3], ["matrimonial", suelo(-3.1, -3.2, 0.1), 2.6], ["borroso", suelo(4.6, 6.1, 0.1), 2.4],
			["hamaca", suelo(-5.35, 5.7, 1.0), 2.3], ["lyle", mundo.camioneta.to_global(Vector3(-0.75, 1.25, -0.25)), 2.4]]:
		var it := Interactivo.crear(self, d[1], Textos.ui("hablar" if d[0] in ["senora", "hamaca", "lyle"] else "mirar"), d[2], 20.0)
		it.usado.connect(_ver.bind(d[0], it))
		puntos.append(it)
	var tel := telefono()          # enfrente, en la tienda: por ahora dice bien la hora
	await probar_telefono(tel)
	var t := 0.0
	while ((vistos.size() < 3 or not vistos.has("senora") or ocupado) and t < 120.0) or al_telefono:
		t += await cuadro()
		piloto_meta = null
		if not ocupado:
			for it in puntos:
				if is_instance_valid(it) and it.activo:
					piloto_meta = it
					break
			if dir.piloto and vistos.size() < 5 and vistos.size() >= 3:
				pass
		if ocupado and vistos.size() >= 5:
			break
	piloto_meta = null
	tel.quitar()
	await esperar(2.0)
	await _dee_llega(puntos)
	await ui.fundir(1.0, 1.6)


func _toser() -> void:
	while is_inside_tree():
		await esperar(randf_range(6.0, 12.0))
		if is_inside_tree() and not gente.is_empty():
			var a: Actor = gente.pick_random()
			if a.is_inside_tree():
				Sonido.efecto("tos_%d" % randi_range(1, 2), 0.35, a.global_position + Vector3(0, 1.4, 0), 0.15)


func _ver(clave: String, it: Interactivo) -> void:
	ocupado = true
	it.activo = false
	vistos[clave] = true
	match clave:
		"senora":
			await _darse_vuelta(senora)
			await ui.decir("e4_taparon")
			await ui.elegir("e4_robaron")
			await esperar(0.5)
			await ui.decir("e4_noroban")
			await esperar(0.7)
			senora.rotation.y = deg_to_rad(9)       # otra vez hacia el bosque, como los demás
			Sonido.efecto("paso_1", 0.25, senora.global_position)
		"enorme":
			gente[0].girar_cabeza(0, 8)
			for i in 3:
				Sonido.efecto("palmada", 0.4, gente[0].global_position)
				await esperar(0.5)
			await esperar(0.8)
			gente[0].girar_cabeza(38, 10)       # mira al jugador, asiente, sigue
			await esperar(1.2)
			gente[0].girar_cabeza(38, -8)
			await esperar(0.35)
			gente[0].girar_cabeza(38, 8)
			await esperar(0.6)
			gente[0].girar_cabeza(0, 0)
		"matrimonial":
			j.puede_caminar = false
			await j.bajar_ojos(1.75, 0.5)
			await esperar(2.2)
			j.bajar_ojos(Jugador.OJOS, 0.5)
			j.puede_caminar = true
		"borroso":
			await ui.decir("e4_borroso")
		"hamaca":
			await ui.decir("e4_hamaca")
			gente[1].girar_cabeza(20, -10)
			await esperar(1.2)
			gente[1].girar_cabeza(-20, -10)
		"lyle":
			lyle.girar_cabeza(64, 0)
			await ui.decir("e4_sentado")
			await esperar(0.5)
			lyle.girar_cabeza(0, 0)
	ocupado = false


func _darse_vuelta(a: Actor) -> void:
	Sonido.efecto("paso_2", 0.3, a.global_position)
	_mirar_a_jugador(a)
	await esperar(0.6)


func _dee_llega(puntos: Array[Interactivo]) -> void:
	# aparece detrás de donde el jugador mira, y se acerca con ruido de botellas
	dee = actor("dee", "cervezas", DEE.x, DEE.y, 0)
	for v in ["agarre_i", "agarre_d"]:
		pass
	dee.colgar("agarre_i", Materiales.pieza("cocina", "cerveza"), Transform3D(Basis.IDENTITY, Vector3(0.0, -0.10, 0)))
	var b2 := Materiales.pieza("cocina", "cerveza")
	dee.hueso("agarre_d").add_child(b2)
	b2.position = Vector3(0, -0.10, 0)
	_mirar_a_jugador(dee)
	Sonido.efecto("botellas", 0.6, dee.global_position + Vector3(0, 1.0, 0))
	var ni := Interactivo.crear(self, dee.global_position + Vector3(0, 1.3, 0), Textos.ui("hablar"), 2.3, 26.0)
	piloto_meta = ni
	var listo := [false]
	ni.usado.connect(func(): listo[0] = true)
	var t := 0.0
	while not listo[0]:
		t += await cuadro()
		_mirar_a_jugador(dee)
		if t > 9.0:
			t = 0.0
			Sonido.efecto("botellas", 0.5, dee.global_position + Vector3(0, 1.0, 0))
	piloto_meta = null
	ni.quitar()
	for it in puntos:
		if is_instance_valid(it):
			it.activo = false
	j.puede_caminar = false
	await j.mirar_a(dee.global_position + Vector3(0, 1.42, 0), 0.6)
	await ui.decir("e4_turnos")
	await ui.decir("e4_volteate")
	# hay que darse la vuelta de verdad
	var fuera := 0.0
	while fuera < 2.1:
		var dt := await cuadro()
		var a := _angulo_a(dee.global_position)
		if dir.piloto:
			piloto_mira = j.global_position * 2.0 - dee.global_position + Vector3(0, 1.5, 0)
		if a > 95.0:
			if fuera == 0.0:
				Sonido.efecto("cierre", 0.7, dee.global_position + Vector3(0, 1.1, 0))
			fuera += dt
		elif fuera > 0.0 and fuera < 1.9:
			fuera = 0.001      # si espía, Dee espera
	dee.soltar("agarre_i")
	b2.queue_free()
	dee.poner_pose("pijama_cruzada")
	piloto_mira = dee.global_position + Vector3(0, 1.3, 0)
	while _angulo_a(dee.global_position) > 34.0:
		await cuadro()
	piloto_mira = null
	_mirar_a_jugador(dee)
	await esperar(0.9)
	await ui.decir("e4_nodigas")
	await esperar(0.4)
	await ui.decir("e4_despiertame")
	await ui.elegir("e4_paraque")
	await ui.decir("e4_paraque")
	await esperar(0.7)
	await _la_camara()
	j.puede_caminar = true


## La videocámara de la hermana, con un visor ruso pegado con cinta.
func _la_camara() -> void:
	dee.girar_cabeza(30, -14)
	await ui.decir("e4_camara")
	dee.girar_cabeza(0, 0)
	j.puede_caminar = true
	await esperar_uso(camara.global_position, Textos.ui("tomar_camara"), 2.4, 30.0)
	j.puede_caminar = false
	camara.visible = false
	j.dar_camara()
	Sonido.efecto("camara_sube", 0.4, null, 0.0)
	await ui.decir("e4_graba")
	j.filtro.set_shader_parameter("aumento", 2.6)       # todavía hay luz
	ui.avisar(Textos.ui("subir_camara"))
	# alguien, atrás de Dee, entre los troncos. Solo sale en el visor, y nadie lo nombra.
	var f := dee.global_position - j.global_position
	f.y = 0
	var lugar := hueco_a_la_vista(f.rotated(Vector3.UP, 0.10), f.length() + 11.0)
	var q := quien_en(lugar.x, lugar.z)
	q.callar()
	q.visible = false
	q.mirar_hacia(j.global_position, 10.0)
	var t := 0.0
	var arriba := 0.0
	var dicho := false
	var con_visor := 0.0
	while t < 26.0 and con_visor < 3.4:
		var dt := await cuadro()
		t += dt
		_mirar_a_jugador(dee)
		piloto_camara = true
		piloto_mira = dee.global_position + Vector3(0, 1.35, 0) if dir.piloto else null
		q.visible = j._noc_t > 0.5
		if j.camara_arriba:
			arriba += dt
			if j.nocturna:
				con_visor += dt
				ui.avisar("")
			elif dicho and not ui.hablando:
				ui.avisar(Textos.ui("visor"))
			elif not dicho:
				ui.avisar("")
		if not dicho and arriba > 1.1 and _angulo_a(dee.global_position) < 22.0:
			dicho = true
			ui.decir("e4_amino")
	ui.avisar("")
	q.queue_free()
	piloto_camara = false
	piloto_mira = null
	await esperar(0.8)
	j.subir_camara(false)
	await esperar(0.5)


func _angulo_a(p: Vector3) -> float:
	var d := p - j.global_position
	var f := Vector2(-sin(j.yaw), -cos(j.yaw))
	return rad_to_deg(absf(f.angle_to(Vector2(d.x, d.z))))


func _mirar_a_jugador(a: Actor) -> void:
	var d := j.global_position - a.global_position
	a.rotation.y = atan2(-d.x, -d.z)


func plano(_n: int) -> void:
	# plano general: bultos junto a las carpas y gente de pie que no se mira
	if dir.args.has("visor"):
		dee = actor("dee", "pijama_cruzada", DEE.x, DEE.y)
		j.colocar(-0.2, 3.7, dee.position + Vector3(0, 1.3, 0))
		_mirar_a_jugador(dee)
		j.dar_camara()
		j.filtro.set_shader_parameter("aumento", 2.6)
		var f := (dee.position - j.position).normalized()
		var q := quien_en(dee.position.x + f.x * 11.0 + 1.2, dee.position.z + f.z * 11.0)
		q.mirar_hacia(j.position, 10.0)
		j.camara_arriba = true
		j.nocturna = dir.args.visor == "1"
		j._cam_t = 1.0
		return
	# todos miran al mismo lado, hacia el bosque
	var pos := {"enorme": [2.3, -1.4, 6.0], "senora": [-3.0, 0.2, 14.0], "muchacho": [3.9, 1.6, -4.0], "hamaca": [-1.5, -2.2, 2.0]}
	tocon.visible = false
	camara.visible = false
	for a in gente:
		var q: Array = pos[a.quien]
		a.position = suelo(q[0], q[1])
		a.rotation.y = deg_to_rad(q[2])
	gente[0].poner_pose("parado")
	gente[1].poner_pose("parado")
	for w in [["flaco", -0.9, 4.5, 78.0], ["enorme", 1.7, 4.2, -96.0], ["muchacho", 0.5, 2.5, 160.0]]:
		tapado(w[0], w[1], w[2], deg_to_rad(w[3]))
	for a in [gente[0], gente[1]]:
		_con_almohada(a)
	j.colocar(0.35, 6.9, suelo(0.2, 0.0, 0.52))
	j.fov = 58.0
	j.cam.fov = 58.0


func _exit_tree() -> void:
	if is_instance_valid(lyle):
		lyle.queue_free()
	mundo.reponer()
	j.fov = 66.0
