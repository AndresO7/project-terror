extends Escena
## Grado uno. Bosque, tarde. Buscar hongos tiene que dar gusto.

const TIPOS := ["matsutake_a", "amanita", "matsutake_b", "matsutake_roto", "pina", "matsutake_a", "amanita", "matsutake_b", "pina", "pina", "pina"]
const FILA := [8, 9, 10]
var bultos: Array[Bulto] = []
var puntos: Array[Interactivo] = []
var mano_d: Node3D
var mano_i: Node3D
var en_mano: Node3D        ## pivote delante de la cámara: mano y hongo
var navaja: Node3D
var cesta: Node3D
var dee: Actor
var hechos := 0
var hecha: Interactivo      ## la cama que alguien tendió
var pinas_fila := 0
var ocupado := false
var salir := false
var _dijo := false
var _silba := 4.0
var _giro := Vector2.ZERO
var _mpos := Vector2.ZERO     ## la mano sobre el suelo, relativa al bulto


func preparar() -> void:
	mundo.luz("tarde")
	Reloj.poner(17, 22)
	for i in TIPOS.size():
		var b := Bulto.new()
		add_child(b)
		var p: Vector2 = mundo.libres[i]
		b.position = suelo(p.x, p.y)
		b.armar(mundo, TIPOS[i], i)
		bultos.append(b)
		var it := Interactivo.crear(self, b.global_position + Vector3(0, 0.05, 0), Textos.ui("arrodillarse"), 1.5, 17.0)
		it.usado.connect(_recoger.bind(b, it))
		puntos.append(it)
	mano_d = Materiales.modelo("mano_apoyada_d")
	mano_i = Materiales.modelo("mano_apoyada_i")
	add_child(mano_d)
	add_child(mano_i)
	_manos(false)
	en_mano = Node3D.new()
	j.cam.add_child(en_mano)
	en_mano.visible = false
	var m := Materiales.modelo("mano_palma")
	m.name = "mano"
	en_mano.add_child(m)
	navaja = Node3D.new()
	j.cam.add_child(navaja)
	var n := Materiales.modelo("mano_navaja")
	navaja.add_child(n)
	n.find_child("agarre", true, false).add_child(Materiales.pieza("cocina", "navaja"))
	navaja.visible = false
	cesta = canasta(0.46, 0.10)
	dee = actor("dee", "agachada", -3.4, -7.4, deg_to_rad(28))
	dee.colgar("agarre_i", Materiales.pieza("cocina", "navaja"))
	var cd := canasta(-2.95, -7.75)
	cd.reparent(dee)
	for i in 5:
		echar(cd, "matsutake_b")
	var h: Vector2 = mundo.HECHA
	tender_cama(h.x, h.y, deg_to_rad(38))
	hecha = Interactivo.crear(self, suelo(h.x, h.y, 0.15), Textos.ui("tocar"), 1.9, 34.0)
	hecha.usado.connect(_tocar_cama)


func _exit_tree() -> void:
	for n in [en_mano, navaja]:
		if is_instance_valid(n):
			n.queue_free()


func _manos(si: bool) -> void:
	mano_d.visible = si
	mano_i.visible = si


func jugar() -> void:
	Sonido.escenario({"viento": 0.45, "pajaros": 0.35}, 3.0)
	j.colocar(0.0, 0.62, bultos[0].global_position, 0.55)
	j.congelar()
	_poner_manos(bultos[0], Vector2(0.0, 0.02))
	_manos(true)
	Sonido.efecto("tic", 0.6)
	await esperar(1.0)
	Sonido.efecto("tic", 0.6)
	_tics()
	await ui.titulo(Textos.d.fecha, 2.0, 0.8, 0.8)
	ui.mirilla(true)
	ui.fundir(0.0, 2.2)
	# el primer bulto ya está debajo de las manos
	await _recoger(bultos[0], puntos[0], true)
	ui.avisar(Textos.ui("caminar"))
	j.puede_usar = false
	get_tree().create_timer(5.0, false).timeout.connect(func():
		if not ocupado:
			ui.avisar("")
			j.puede_usar = true)
	var s: Vector2 = mundo.SALIDA
	var it := Interactivo.crear(self, suelo(s.x, s.y, 0.7), Textos.ui("carretera"), 2.6, 40.0)
	it.usado.connect(func(): salir = true)
	it.activo = false
	var t := 0.0
	while not salir:
		var dt := await cuadro()
		t += dt
		var av := clampf(maxf(t / 300.0, hechos / 12.0), 0.0, 1.0)
		mundo.mezclar_luz("tarde", "anochecer", av * 0.62)
		it.activo = hechos >= 3 or t > 150.0
		if dee and not _dijo and j.position.distance_to(dee.position) < 5.2 and not ocupado and not ui.hablando:
			_dijo = true
			ui.decir("e1_bosque")
		_silba -= dt
		if _silba < 0.0 and dee:
			_silba = randf_range(8.0, 13.0)
			Sonido.efecto("silbido", 0.8, dee.position + Vector3(0, 0.8, 0), 0.0)
		_guiar_piloto(it)
	if not _dijo:
		await ui.decir("e1_bosque")
	dir.datos.canasta = dir.datos.canasta if dir.datos.canasta.size() > 0 else ["matsutake_a"]
	await ui.fundir(1.0, 1.4)
	Sonido.callar_ambientes(1.0)


## Está tibia. Y en otra parte del bosque alguien tararea lo mismo que Dee silba.
func _tocar_cama() -> void:
	hecha.activo = false
	ocupado = true
	j.congelar()
	Sonido.efecto("rodillas", 0.35)
	j.bajar_ojos(0.72, 0.8)
	await j.mirar_a(hecha.global_position, 0.8)
	Sonido.efecto("tela", 0.4)
	await esperar(0.7)
	await ui.nota(Textos.d.olor.cama, 2.2)
	# desde atrás, lejos
	var atras := Vector3(sin(j.yaw), 0, cos(j.yaw))
	var lugar := hueco_a_la_vista(atras, 15.0)
	Sonido.efecto("tarareo_grave", 1.0, lugar + Vector3(0, 1.6, 0), 0.0)
	j.bajar_ojos(Jugador.OJOS, 1.2)
	await esperar(1.0)
	j.congelar(false)
	ocupado = false
	if dir.piloto:
		piloto_mira = lugar + Vector3(0, 1.3, 0)
		get_tree().create_timer(4.0, false).timeout.connect(func(): piloto_mira = null)
	asomar(lugar.x, lugar.z)


func _tics() -> void:
	for i in 3:
		await esperar(1.0)
		Sonido.efecto("tic", 0.5 - 0.15 * i)


func _guiar_piloto(it: Interactivo) -> void:
	if ocupado:
		piloto_meta = null
		return
	for i in bultos.size():
		if is_instance_valid(puntos[i]) and puntos[i].activo and puntos[i].usos == 0:
			piloto_meta = puntos[i]
			return
	piloto_meta = hecha if hecha.activo and hechos >= 3 else it


## Rejilla del suelo frente a la cámara: derecha y hacia adelante según la mirada.
func _ejes() -> Array[Vector2]:
	var r := Vector2(cos(j.yaw), -sin(j.yaw))
	var f := Vector2(-sin(j.yaw), -cos(j.yaw))
	return [r, f]


func _poner_manos(b: Bulto, p: Vector2) -> void:
	_mpos = p
	var e := _ejes()
	var d := b.global_position + Vector3(p.x, 0, p.y)
	var a := deg_to_rad(9)
	mano_d.global_position = d + Vector3(e[0].x, 0, e[0].y) * 0.075 - Vector3(e[1].x, 0, e[1].y) * 0.165 + Vector3(0, 0.075, 0)
	mano_d.rotation = Vector3(-0.22, j.yaw + 0.16, 0)
	var q := b.global_position - Vector3(e[0].x, 0, e[0].y) * 0.215 - Vector3(e[1].x, 0, e[1].y) * 0.17
	mano_i.global_position = q + Vector3(0, 0.072, 0)
	mano_i.rotation = Vector3(-0.22, j.yaw - 0.24, 0)


func _recoger(b: Bulto, it: Interactivo, ya := false) -> void:
	if ocupado:
		return
	ocupado = true
	it.activo = false
	ui.avisar("")
	j.congelar()
	j.agachado = false
	if not ya:
		var d := j.position - b.position
		d.y = 0
		d = d.normalized() * 0.62
		j.deslizar(b.position.x + d.x, b.position.z + d.z, 0.7)
		j.bajar_ojos(0.55, 0.7)
		Sonido.efecto("rodillas", 0.4)
		await esperar(0.45)
		await j.mirar_a(b.global_position, 0.45)
		_poner_manos(b, Vector2(0, 0.02))
		_manos(true)
		var e := _ejes()
		var c := b.position + Vector3(e[0].x, 0, e[0].y) * 0.46 + Vector3(e[1].x, 0, e[1].y) * 0.16
		cesta.position = suelo(c.x, c.z)
		cesta.visible = true
	# --- apartar
	j.captura_arrastre = true
	ui.avisar(Textos.ui("apartar"))
	var ruido_t := 0.0
	while b.estado == Bulto.E.OCULTO:
		var dt := await cuadro()
		piloto_arrastra = _piloto_barre()
		ruido_t -= dt
		var a := _tomar_arrastre()
		if a != Vector2.ZERO:
			for paso in ceili(a.length() / 0.03):
				var h := a / ceilf(a.length() / 0.03)
				_mpos = (_mpos + h).limit_length(0.34)
				if b.barrer(_mpos, h) > 0 and ruido_t <= 0.0:
					ruido_t = 0.16
					Sonido.efecto("hojarasca_%d" % randi_range(1, 4), clampf(a.length() * 9.0, 0.15, 0.7))
			_poner_manos(b, _mpos)
		if b.despejado() > 0.74:
			b.descubrir()
	piloto_arrastra = Vector2.ZERO
	ui.avisar("")
	await esperar(0.5)
	# --- levantar
	await _elegir_o_piloto(["levantar"])
	Sonido.efecto("levantar", 0.6)
	_manos(false)
	b.estado = Bulto.E.EN_MANO
	b.hongo.visible = false
	var guardado := await _revisar(b)
	# --- tapar
	_manos(true)
	_poner_manos(b, Vector2(0.10, 0.10))
	ui.avisar(Textos.ui("tapar"))
	ruido_t = 0.0
	var falta := 1.0
	while falta > 0.035:
		var dt := await cuadro()
		piloto_arrastra = _piloto_barre()
		ruido_t -= dt
		var a := _tomar_arrastre()
		if a != Vector2.ZERO:
			_mpos = (_mpos + a).limit_length(0.30)
			_poner_manos(b, _mpos)
			falta = b.tapar(a.length() * 2.1)
			if ruido_t <= 0.0:
				ruido_t = 0.16
				Sonido.efecto("hojarasca_%d" % randi_range(1, 4), clampf(a.length() * 8.0, 0.15, 0.6))
	piloto_arrastra = Vector2.ZERO
	b.estado = Bulto.E.TAPADO
	b.hueco.visible = guardado == false
	b.hueco.visible = false
	j.captura_arrastre = false
	ui.avisar("")
	_manos(false)
	cesta.visible = true
	j.bajar_ojos(Jugador.OJOS, 0.7)
	await esperar(0.6)
	hechos += 1
	j.congelar(false)
	ocupado = false
	var i := bultos.find(b)
	if i in FILA:
		pinas_fila += 1
		if pinas_fila == 1 and dee:       # se fue sin que nadie la viera
			dee.position = suelo(-12.5, -27.0)
			dee.visible = false
		if pinas_fila == 3:
			_grito()


func _grito() -> void:
	await esperar(0.7)
	Sonido.efecto("eco", 0.35, suelo(-10, -24, 1.0))
	ui.decir("e1_siguiente")


## Opciones dentro de la recolección; sin corchetes porque son acciones de las manos.
func _elegir_o_piloto(claves: Array) -> int:
	var t: Array = claves.map(func(k): return Textos.ui(k))
	return await ui.elegir_de(t, false)


func _tomar_arrastre() -> Vector2:
	var a := j.arrastre
	j.arrastre = Vector2.ZERO
	if a == Vector2.ZERO:
		return a
	var e := _ejes()
	return (e[0] * a.x - e[1] * a.y) * 0.00092


func _piloto_barre() -> Vector2:
	var t := Engine.get_process_frames() * 0.55
	return Vector2(cos(t) * 90.0, sin(t * 0.63) * 80.0)


## El hongo en la mano: girarlo, olerlo, cortarlo o devolverlo. Devuelve si se guardó.
func _revisar(b: Bulto) -> bool:
	_tomar_hongo(b.tipo)
	en_mano.visible = true
	en_mano.position = Vector3(0.10, -0.34, -0.36)
	var tw := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_property(en_mano, "position", Vector3(0.045, -0.055, -0.27), 0.55)
	j.pitch = lerpf(j.pitch, -0.45, 0.0)
	await tw.finished
	Sonido.efecto("roce", 0.3)
	ui.avisar(Textos.ui("girar"))
	var listo := false
	var guarda := false
	var claves := ["oler", "cortar", "devolver"] if b.tipo != "pina" else ["oler", "devolver"]
	while not listo:
		ui.mostrar_opciones(claves.map(func(k): return Textos.ui(k)), false)
		var eleccion := [-1]
		var fn := func(i: int): eleccion[0] = i
		ui.elegido.connect(fn, CONNECT_ONE_SHOT)
		while eleccion[0] < 0:
			var _dt := await cuadro()
			piloto_arrastra = Vector2(14, 5)
			var a := j.arrastre
			j.arrastre = Vector2.ZERO
			# gira la muñeca, no la cámara: hasta donde da una muñeca
			_giro = Vector2(clampf(_giro.x + a.x * 0.0055, -1.25, 1.25), clampf(_giro.y + a.y * 0.0055, -0.75, 0.95))
			en_mano.basis = Basis(Vector3.RIGHT, _giro.y) * Basis(Vector3.UP, _giro.x) * _de_frente()
			if a.length() > 20.0 and randf() < 0.06:
				Sonido.efecto("roce", 0.12)
		piloto_arrastra = Vector2.ZERO
		ui.ocultar_opciones()
		match claves[eleccion[0]]:
			"oler":
				var t2 := create_tween().set_trans(Tween.TRANS_SINE)
				t2.tween_property(en_mano, "position", Vector3(0.03, -0.035, -0.17), 0.5)
				Sonido.efecto("olfato", 0.35)
				await ui.nota(Textos.d.olor[Bulto.familia(b.tipo)], 2.0)
				var t3 := create_tween().set_trans(Tween.TRANS_SINE)
				t3.tween_property(en_mano, "position", Vector3(0.045, -0.055, -0.27), 0.4)
				if dir.piloto:
					ui.piloto_elige = 1
			"cortar":
				guarda = true
				listo = true
			"devolver":
				listo = true
	ui.avisar("")
	if dir.piloto:
		ui.piloto_elige = 0
	if guarda:
		navaja.visible = true
		navaja.position = Vector3(0.28, -0.20, -0.30)
		navaja.rotation = Vector3(0.3, 1.1, 0.2)
		var t4 := create_tween().set_trans(Tween.TRANS_SINE)
		t4.tween_property(navaja, "position", Vector3(0.12, -0.115, -0.265), 0.28)
		t4.tween_property(navaja, "position", Vector3(0.015, -0.125, -0.26), 0.22)
		await esperar(0.3)
		Sonido.efecto("corte", 0.7)
		await t4.finished
		b.estado = Bulto.E.CORTADO
		dir.datos.canasta.append(b.tipo)
	else:
		b.estado = Bulto.E.DEVUELTO
	var t5 := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	t5.set_parallel()
	t5.tween_property(en_mano, "position", Vector3(0.34 if guarda else 0.05, -0.42, -0.36), 0.4)
	t5.tween_property(navaja, "position", Vector3(0.3, -0.4, -0.3), 0.4)
	await t5.finished
	en_mano.visible = false
	navaja.visible = false
	if guarda:
		Sonido.efecto("canasta", 0.5)
		echar(cesta, b.tipo)
	return guarda


func _tomar_hongo(tipo: String) -> void:
	en_mano.basis = _de_frente()
	_giro = Vector2.ZERO
	var m: Node3D = en_mano.get_node("mano")
	# la palma hacia arriba, el hongo acostado encima con las láminas hacia quien mira
	m.rotation = Vector3(0, 0, PI)
	m.position = Vector3.ZERO
	var ag: Node3D = m.find_child("agarre", true, false)
	for h in ag.get_children():
		h.queue_free()
	var h := Materiales.pieza("hongos", tipo)
	ag.add_child(h)
	h.rotation.y = 0.6
	# el pivote queda en el hongo
	var c := m.transform * _hasta(m, ag)
	m.position = -(c * Vector3(0, 0.055, 0))


func _de_frente() -> Basis:
	return Basis(Vector3.RIGHT, 0.62) * Basis(Vector3.UP, 0.22)


func _hasta(raiz: Node3D, n: Node3D) -> Transform3D:
	var t := Transform3D.IDENTITY
	var x := n
	while x != raiz:
		t = x.transform * t
		x = x.get_parent()
	return t


func plano(n: int) -> void:
	if dir.args.has("cama"):       # la cama tendida, y quien mira desde los troncos
		var h: Vector2 = mundo.HECHA
		cesta.visible = false
		if dir.args.cama == "lejos":
			j.colocar(-4.7, 5.2, suelo(h.x, h.y, 0.1))
			var l := hueco_a_la_vista(Vector3(sin(j.yaw), 0, cos(j.yaw)), 15.0)
			var q := quien_en(l.x, l.z)
			j.encarar(l + Vector3(0, 1.2, 0))
			q.mirar_hacia(j.position, 10.0)
		else:
			j.colocar(-4.7, 5.2, suelo(h.x, h.y, 0.1))
	elif n == 1:
		mundo.luz("tarde")
		j.colocar(0.0, 0.66, bultos[0].global_position + Vector3(0.0, 0.05, -0.10), 0.50)
		_poner_manos(bultos[0], Vector2(0.17, 0.06))
		_manos(true)
		cesta.visible = false
	else:
		mundo.luz("tarde")
		j.colocar(0.0, 1.4, Vector3(5.2, 1.0, -5.6), 1.3)
		_tomar_hongo("matsutake_a")
		en_mano.visible = true
		en_mano.position = Vector3(-0.005, 0.006, -0.235)
		cesta.visible = false
