extends Escena
## Pijamas. La escena cómica: todos caminan muy serios con la almohada bajo el brazo.

var gente: Array[Actor] = []
var lyle: Actor
var dee: Actor
var vistos := {}
var ocupado := false
var hamaca: Node3D
const DEE := Vector2(-1.5, 1.9)


func _init() -> void:
	conjunto = "campamento"


func preparar() -> void:
	mundo.luz("atardecer")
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
	var h := actor("hamaca", "mira_abajo", -5.35, 5.55, deg_to_rad(188))
	gente.append(h)
	# contornos a la vista: dan risa y enseñan la regla
	contorno(-3.4, -3.2, deg_to_rad(-30)).mostrar("matrimonial", 1.0, 3)
	contorno(4.6, 6.1, deg_to_rad(70)).mostrar("borroso", 1.0, 5)
	contorno(-7.0, 0.9, deg_to_rad(200)).mostrar("jugador_boca_arriba", 1.02, 9)
	# los que caminan
	for w in [["senora", [Vector2(-2.6, 0.6), Vector2(-4.4, -1.6), Vector2(-5.2, 1.6)]], ["barbudo", [Vector2(3.4, 3.8), Vector2(3.2, 0.6), Vector2(4.6, -1.0), Vector2(5.4, 0.2)]],
			["flaco", [Vector2(-1.2, 4.6), Vector2(2.6, 5.0), Vector2(0.4, 6.6)]]]:
		var pts: Array[Vector3] = []
		for q in w[1]:
			pts.append(suelo(q.x, q.y))
		var a := actor(w[0], "camina_a", w[1][0].x, w[1][0].y)
		_con_almohada(a)
		a.pasear(pts, ["camina_a", "camina_b"], randf_range(0.55, 0.75))
		gente.append(a)
	var mu := actor("muchacho", "parado", 5.9, 5.2, deg_to_rad(50))
	_con_almohada(mu)
	gente.append(mu)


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
	for d in [["enorme", suelo(3.3, -2.5, 0.8), 2.3], ["matrimonial", suelo(-3.1, -3.2, 0.1), 2.6], ["borroso", suelo(4.6, 6.1, 0.1), 2.4],
			["hamaca", suelo(-5.35, 5.7, 1.0), 2.3], ["lyle", mundo.camioneta.to_global(Vector3(-0.75, 1.25, -0.25)), 2.4]]:
		var it := Interactivo.crear(self, d[1], Textos.ui("hablar" if d[0] in ["hamaca", "lyle"] else "mirar"), d[2], 20.0)
		it.usado.connect(_ver.bind(d[0], it))
		puntos.append(it)
	var tel := telefono()          # enfrente, en la tienda: por ahora dice bien la hora
	await probar_telefono(tel)
	var t := 0.0
	while ((vistos.size() < 3 or ocupado) and t < 110.0) or al_telefono:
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
	await esperar(1.0)
	j.puede_caminar = true


func _angulo_a(p: Vector3) -> float:
	var d := p - j.global_position
	var f := Vector2(-sin(j.yaw), -cos(j.yaw))
	return rad_to_deg(absf(f.angle_to(Vector2(d.x, d.z))))


func _mirar_a_jugador(a: Actor) -> void:
	var d := j.global_position - a.global_position
	a.rotation.y = atan2(-d.x, -d.z)


func plano(_n: int) -> void:
	# plano general: seis personas con almohada, muy serias
	for a in gente:
		a.camino.clear()
	var pos := {"enorme": [0.95, 2.1, 172.0], "senora": [-0.55, 3.1, 196.0], "barbudo": [2.15, 2.6, 158.0], "flaco": [-1.75, 2.0, 208.0], "muchacho": [2.75, 3.7, 150.0], "hamaca": [-2.45, 3.5, 200.0]}
	for a in gente:
		var q: Array = pos[a.quien]
		a.position = suelo(q[0], q[1])
		a.rotation.y = deg_to_rad(q[2])
	gente[0].poner_pose("parado")
	gente[1].poner_pose("parado")
	for a in [gente[0], gente[1]]:
		_con_almohada(a)
	gente[2].poner_pose("camina_a")
	gente[3].poner_pose("camina_b")
	gente[4].poner_pose("camina_a")
	j.colocar(0.35, 7.3, suelo(0.15, 0.0, 0.98))
	j.fov = 58.0
	j.cam.fov = 58.0


func _exit_tree() -> void:
	if is_instance_valid(lyle):
		lyle.queue_free()
	j.fov = 66.0
