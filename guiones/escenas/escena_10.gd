extends Escena
## El cartón. No falta nadie: están todos ahí, dormidos en la misma postura. Lyle guarda sus cosas y se va.

const OTRA := Vector2(-5.6, 14.3)          ## la camioneta con el motor prendido
var fila := {}
var lyle: Actor
var chofer: Actor
var otra: Node3D
var carton: Node3D
var mano: Node3D
var faros: Array[SpotLight3D] = []
var _llamados := 0
var camas: Array[Node3D] = []
var q: Quien


func _init() -> void:
	conjunto = "campamento"


func preparar() -> void:
	mundo.mezclar_luz("anochecer", "noche", 0.30)
	mundo.fuego(0.35)
	mundo.aire.respira = 0.8
	mundo.aire.agua_a_otra_hora("amanecer")
	mundo.escribir(Textos.d.carton.pidas, 108)
	Reloj.poner(19, 12)
	var c: Vector2 = mundo.CLARO
	fila = durmientes(c)
	luz_del_agua()
	# los que se durmieron arriba, junto a sus carpas
	for d in [["enorme", Vector2(3.5, 1.3), 100.0], ["barbudo", Vector2(-4.5, 2.2), -60.0], ["senora", Vector2(-1.4, 3.6), 140.0]]:
		fila[d[0]] = tapado(d[0], d[1].x, d[1].y, deg_to_rad(d[2]))
	# y camas hechas, que esperan
	for b in [[-2.9, -4.3, 62.0], [2.9, 5.6, -70.0], [-3.2, 5.4, 20.0]]:
		camas.append(tender_cama(b[0], b[1], deg_to_rad(b[2])))
	tender_cama(c.x + LUGAR_LIBRE.x, c.y + LUGAR_LIBRE.y, deg_to_rad(5.0))      # al final de la fila
	for q in [Vector2(2.4, 2.1), Vector2(-3.4, 3.2), Vector2(-0.7, 1.2), Vector2(7.0, -1.6), Vector2(-7.2, -0.6)]:
		taza_servida(suelo(q.x, q.y, 0.0), q.x)
	# el conductor
	otra = Materiales.modelo("camioneta")
	poner(otra, OTRA.x, OTRA.y, deg_to_rad(82))
	for h in otra.find_children("*", "MeshInstance3D", true, false):
		var mi := h as MeshInstance3D
		for i in mi.mesh.get_surface_count():
			if mi.mesh.surface_get_material(i).resource_name.begins_with("pintura"):
				mi.set_surface_override_material(i, Materiales.crear("pintura_auto", {"tinte": Color(1.45, 0.95, 0.62)}))
	chofer = actor("barbudo", "al_volante", 0, 0, 0.0, "dormida")
	chofer.reparent(otra)
	chofer.transform = Transform3D(Basis.IDENTITY, Vector3(-0.40, 0.955, 0.10))
	_faros(otra, 5.0, 14.0)
	var tablero := OmniLight3D.new()
	tablero.light_color = Color(0.95, 0.72, 0.38)
	tablero.light_energy = 2.0
	tablero.omni_range = 1.5
	otra.add_child(tablero)
	tablero.position = Vector3(-0.62, 1.34, -0.66)
	for k in [-1.6, -0.5, 0.6, 1.7]:
		_estorbos.append(Vector3(OTRA.x + k, OTRA.y, 1.0))
	mundo.obstaculos.append_array(_estorbos)
	# Lyle ya guardó la balanza
	mundo.balanza.visible = false
	_lampara_en = mundo.lampara.transform
	lyle = actor("lyle", "mostrador", mundo.PUESTO.x + 0.08, mundo.PUESTO.y - 0.64, PI, "seria")


var _estorbos: Array[Vector3] = []
var _lampara_en: Transform3D


func _exit_tree() -> void:
	for e in _estorbos:
		mundo.obstaculos.erase(e)
	mundo.lampara.reparent(mundo.mesa)
	mundo.lampara.transform = _lampara_en


func _faros(cam: Node3D, fuerza: float, alcance: float) -> Array[SpotLight3D]:
	var r: Array[SpotLight3D] = []
	for s in [-1, 1]:
		var l := SpotLight3D.new()
		l.light_color = Color(1.0, 0.86, 0.62)
		l.light_energy = fuerza
		l.spot_range = alcance
		l.spot_angle = 30.0
		l.shadow_enabled = s > 0
		l.shadow_bias = 0.06
		cam.add_child(l)
		l.position = Vector3(s * 0.64, 0.92, -2.36)
		l.rotation.x = -0.05
		r.append(l)
	return r


func jugar() -> void:
	var c: Vector2 = mundo.CLARO
	Sonido.escenario({"aliento": 0.55, "viento": 0.10}, 2.0)
	fuente("motor", otra, 0.55, 46.0)
	fuente("fogata", mundo.fogata, 0.35, 14.0)
	j.colocar(c.x + 1.5, c.y + 4.4, suelo(c.x, c.y - 0.6, 0.2))
	ui.mirilla(true)
	await ui.fundir(0.0, 2.0)
	ui.avisar(Textos.ui("apurar"))
	var puntos: Array[Interactivo] = []
	for d in fila:
		var it := Interactivo.crear(self, fila[d].cabeza.global_position + Vector3(0, 0.05, 0), Textos.ui("llamar"), 2.2, 16.0)
		it.usado.connect(_llamar_a.bind(fila[d], it))
		puntos.append(it)
	var v := Interactivo.crear(self, otra.to_global(Vector3(-0.95, 1.30, -0.15)), Textos.ui("llamar"), 2.0, 26.0)
	v.usado.connect(_llamar_a.bind(chofer, v))
	var tel := telefono()
	var h := Interactivo.crear(self, lyle.global_position + Vector3(0, 1.35, 0), Textos.ui("hablar"), 2.3, 24.0)
	var hablo := [false]
	h.usado.connect(func(): hablo[0] = true)
	_sube_alguien()
	# el autopiloto: llama a una, sube, se hace el dormido, cruza, mira al conductor y va con Lyle
	var plan := [puntos[2], null, null, null, v, null, h]
	var rutas := {1: [suelo(c.x + 0.8, c.y + 5.6), suelo(-3.0, -13.0), suelo(-3.1, -8.0), suelo(-2.5, -5.4)], 3: [suelo(-1.3, -2.9), suelo(1.6, -1.6), suelo(2.0, 0.6), suelo(1.9, 4.0), suelo(1.7, 8.2), suelo(-1.9, 11.4), suelo(-2.3, 14.5), suelo(-3.6, 16.0), suelo(-5.5, 16.2)], 5: [suelo(-3.6, 16.0), suelo(-2.3, 14.5), suelo(-1.9, 12.4), suelo(-0.4, 11.8)]}
	_ruta_entera.assign([suelo(-3.1, -8.0)] + rutas[3])
	if dir.args.has("telefono"):
		plan = [puntos[2], null, null, null, v, null, tel, null, h]
		rutas[5] = [suelo(-3.6, 16.6), suelo(-1.0, 17.4), suelo(tel.global_position.x + 0.1, tel.global_position.z - 1.3)]
		rutas[7] = [suelo(-1.0, 17.4), suelo(-0.6, 12.4)]
	var paso := 0
	var fingio := false
	var t := 0.0
	while not hablo[0] or al_telefono:
		t += await cuadro()
		if t > 9.0:
			ui.avisar("")
		if paso == 2 and dir.piloto:      # la cama libre
			if not fingio and not is_instance_valid(_finge):
				_finge = _la_cama(0)
			piloto_meta = _finge if not _fingiendo and is_instance_valid(_finge) else null
			if t > 200.0 or j.position.z > 7.0:      # pasó sin acostarse, o ya no hay de quién esconderse
				fingio = true
			if _fingiendo:
				fingio = true
			elif fingio:
				piloto_meta = null
				paso = 3
		elif paso < plan.size():
			var x: Variant = plan[paso]
			if x == null:
				if piloto_ruta.is_empty() and piloto_meta != null:
					piloto_meta = null
				if not rutas.has(paso):
					paso += 1
				else:
					piloto_ruta.assign(rutas[paso])
					rutas.erase(paso)
					rutas[-paso] = true
				if piloto_ruta.is_empty():
					paso += 1
			elif not piloto_ruta.is_empty():
				piloto_meta = null
			elif x.usos > 0 and x != h:
				piloto_meta = null
				paso += 1
			else:
				piloto_meta = x
	piloto_meta = null
	ui.avisar("")
	if is_instance_valid(q):
		q.queue_free()
	for it in puntos:
		it.quitar()
	v.quitar()
	tel.quitar()
	h.quitar()
	await _se_va()


var _finge: Interactivo
func _la_cama(i: int) -> Interactivo:
	for it: Interactivo in get_tree().get_nodes_in_group("interactivo"):
		if it.texto == Textos.ui("fingir") and Vector2(it.global_position.x - camas[i].position.x, it.global_position.z - camas[i].position.z).length() < 0.5:
			return it
	return null


## Alguien anda por el campamento, tapando a los que se durmieron. No ve, pero oye.
func _sube_alguien() -> void:
	while j.position.z < -13.5:
		await cuadro()
	q = quien_en(3.2, 2.7)
	q.rondar([suelo(2.9, 2.3), suelo(1.1, 4.4), suelo(-3.5, 3.3), suelo(-2.9, 0.4), suelo(-0.7, -3.4), suelo(2.6, -1.9)] as Array[Vector3], {0: 6.0, 2: 6.0})
	Sonido.espacio(0.6)
	q.tararear(0.9)
	ui.avisar(Textos.ui("bajo"))
	get_tree().create_timer(7.0, false).timeout.connect(func():
		if is_inside_tree() and not _fingiendo:
			ui.avisar(Textos.ui("aire")))
	get_tree().create_timer(13.0, false).timeout.connect(func():
		if is_inside_tree() and not _fingiendo:
			ui.avisar(""))
	await a_escondidas(q, camas, suelo(-3.0, -11.6), suelo(-1.0, -2.0, 1.2), func(): return j.position.z > 8.0)
	# baja hacia el claro, con los otros
	q.oido = 0.0
	q.rondar([suelo(-1.3, -2.9), suelo(-3.1, -8.0), suelo(-3.0, -13.0), suelo(-3.4, -30.0)] as Array[Vector3])
	while is_instance_valid(q) and q.position.z > -14.0:
		await cuadro()
	if is_instance_valid(q):
		q.queue_free()


## Nadie contesta. Lo que contesta es el soplo, que es de todos a la vez.
func _llamar_a(a: Actor, it: Interactivo) -> void:
	_llamados += 1
	j.sonar(0.9)
	j.congelar()
	await j.mirar_a(a.cabeza.global_position, 0.7)
	await esperar(1.5)
	Sonido.ambiente("aliento", 0.55 + 0.08 * minf(_llamados, 5), 1.0)
	mundo.aire.respira = 0.8 + 0.12 * minf(_llamados, 5)
	await esperar(0.8)
	j.congelar(false)
	it.activo = false


func _se_va() -> void:
	j.congelar()
	await j.mirar_a(lyle.global_position + Vector3(0, 1.35, 0), 0.8)
	# paga lo que debía
	lyle.poner_pose("cuenta")
	var fajo := Materiales.pieza("cocina", "billetes")
	fajo.scale = Vector3.ONE * 0.9
	lyle.colgar("agarre_i", fajo, Transform3D(Basis.from_euler(Vector3(0, 0, PI / 2)), Vector3(0.02, 0, 0)))
	for i in 7:
		Sonido.efecto("billete", 0.4, lyle.cabeza.global_position)
		await esperar(0.24)
	Sonido.efecto("papel", 0.4)
	await esperar(0.7)
	lyle.soltar("agarre_i")
	# guarda la lámpara y la tabla; el cartón lo deja
	mundo.lampara.visible = false
	Sonido.efecto("clic", 0.4)
	await ui.fundir(1.0, 0.5)
	Sonido.efecto("madera", 0.5)
	carton = Materiales.modelo("carton")
	add_child(carton)
	carton.add_child(mundo.letras.duplicate())
	poner_carton()
	mundo.mesa.visible = false
	await esperar(0.9)
	Sonido.efecto("caja", 0.5)
	await esperar(1.2)
	_despedida()
	faros = _faros(mundo.camioneta, 6.0, 16.0)
	await ui.fundir(0.0, 0.9)
	j.congelar(false)
	j.puede_caminar = false
	await esperar(0.8)
	await esperar_uso(lyle.global_position + Vector3(0, 1.25, 0), Textos.ui("mano"), 2.6, 30.0)
	await _darle_la_mano()
	# se abrocha el cinturón y se va sentado, muy recto, con las luces altas
	await ui.fundir(1.0, 0.35)
	mano.visible = false
	techo.queue_free()
	mundo.lampara.visible = false
	mundo.luz_gas.visible = false
	lyle.poner_pose("volante")
	lyle.reparent(mundo.camioneta)
	lyle.transform = Transform3D(Basis.IDENTITY, Vector3(-0.40, 0.955, 0.10))
	lyle.cara("seria")
	Sonido.efecto("madera", 0.6)
	await esperar(0.6)
	Sonido.efecto("cierre", 0.35)
	j.encarar(mundo.camioneta.to_global(Vector3(-0.5, 1.3, 0)))
	await ui.fundir(0.0, 0.5)
	await esperar(0.7)
	Sonido.efecto("se_va", 0.7, null, 0.0)
	for f in faros:
		f.light_energy = 26.0
		f.spot_range = 34.0
	await esperar(1.5)
	_a_la_orilla()
	await _manejar()
	lyle.reparent(self)
	await esperar(1.4)
	# queda el cartón donde estaba el puesto
	j.congelar(false)
	j.puede_caminar = true
	piloto_ruta.assign([suelo(4.4, 13.2), suelo(1.6, 12.4)])
	var visto := 0.0
	var t := 0.0
	while visto < 3.0 and t < 40.0:
		var dt := await cuadro()
		t += dt
		if piloto_ruta.is_empty():
			piloto_mira = carton.global_position
		var d := carton.global_position - j.cam.global_position
		if d.length() < 3.6 and d.normalized().dot(-j.cam.global_basis.z) > 0.90:
			visto += dt
	piloto_mira = null
	j.congelar()
	await j.mirar_a(carton.global_position, 1.0)
	await ui.fundir(1.0, 2.0)
	for f in faros:
		f.queue_free()


var techo: OmniLight3D
func _despedida() -> void:
	var k: Vector2 = mundo.CAMION
	lyle.poner_pose("de_pie")
	lyle.position = suelo(k.x - 0.35, k.y + 1.62)
	lyle.rotation.y = deg_to_rad(196)
	techo = OmniLight3D.new()          # la luz de la cabina, con la puerta abierta
	techo.light_color = Color(1.0, 0.80, 0.52)
	techo.light_energy = 1.2
	techo.omni_range = 4.2
	mundo.camioneta.add_child(techo)
	techo.position = Vector3(-0.75, 1.62, -0.75)
	# la lámpara de gas en el suelo, entre los dos, mientras se despiden
	mundo.lampara.reparent(mundo)
	mundo.lampara.global_transform = Transform3D(Basis.IDENTITY, suelo(k.x - 0.75, k.y + 2.45))
	mundo.lampara.visible = true
	mundo.luz_gas.visible = true
	j.colocar(k.x + 0.10, k.y + 3.25, lyle.global_position + Vector3(0, 1.45, 0))


func poner_carton() -> void:
	var p: Vector2 = mundo.PUESTO
	carton.position = suelo(p.x - 0.4, p.y - 0.1, 0.21)
	carton.rotation = Vector3(deg_to_rad(16), deg_to_rad(200), deg_to_rad(3))
	carton.scale = Vector3.ONE
	var l := OmniLight3D.new()          # la claridad de los charcos, que van a otra hora
	l.light_color = Color(0.90, 0.80, 0.66)
	l.light_energy = 1.1
	l.omni_range = 2.6
	add_child(l)
	l.global_position = carton.global_position + Vector3(0.5, 0.75, 1.3)


func _darle_la_mano() -> void:
	j.congelar()
	await j.mirar_a(lyle.global_position + Vector3(0, 1.36, 0), 0.6)
	_mano_propia()
	var tw := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_property(mano, "position", mano.position, 0.9).from(mano.position + Vector3(0.10, -0.32, 0.22))
	Sonido.efecto("tela", 0.3)
	await tw.finished
	await esperar(0.7)
	lyle.girar_cabeza(0, -24)          # la mira, los cinco dedos
	await esperar(3.2)
	lyle.girar_cabeza(0, 4)
	await esperar(1.3)
	lyle.girar_cabeza(-34, 0)          # y no la da
	await esperar(1.2)


func _mano_propia() -> void:
	mano = Materiales.modelo("mano_tendida")
	j.cam.add_child(mano)
	var r := str(dir.args.get("mano", "0.10,-0.15,-0.42,0.25,0.35,-0.55")).split_floats(",")
	mano.position = Vector3(r[0], r[1], r[2])
	mano.rotation = Vector3(r[3], r[4], r[5])
	tree_exiting.connect(mano.queue_free)


## Los que las luces altas barren un momento, a la orilla de la carretera. No es uno.
func _a_la_orilla() -> void:
	for d in [[-0.9, 19.3], [-3.3, 18.5], [-6.4, 18.8], [-8.0, 19.4], [-10.7, 18.4], [-13.4, 18.9]]:
		var a := quien_en(d[0], d[1])
		a.callar()
		a._aire.stop()
		a.mirar_hacia(j.position, 10.0)
		a.visible = false
		orilla.append(a)


var orilla: Array[Quien] = []
var _barrio := false
## Están solo mientras les da la luz. Cuando los faros pasan de largo, la orilla está vacía.
func _barrer() -> void:
	var c: Node3D = mundo.camioneta
	var f := -c.global_basis.z
	for a in orilla:
		var d := a.global_position - (c.global_position + f * 2.3)
		var si := d.length() < 24.0 and rad_to_deg(Vector2(f.x, f.z).angle_to(Vector2(d.x, d.z))) < 23.0 and rad_to_deg(Vector2(f.x, f.z).angle_to(Vector2(d.x, d.z))) > -23.0
		if si and not _barrio:
			_barrio = true
			susto("golpe_sordo", 0.45)
		a.visible = si


func _manejar() -> void:
	var c: Node3D = mundo.camioneta
	# hacia el oeste, por el otro carril: pasa junto a la que sigue con el motor prendido y la alumbra
	var p := Curve3D.new()
	p.add_point(Vector3(c.position.x, 0, c.position.z), Vector3.ZERO, Vector3(-2.2, 0, 0.1))
	p.add_point(Vector3(0.9, 0, 12.9), Vector3(2.0, 0, -1.7), Vector3(-1.8, 0, 1.4))
	p.add_point(Vector3(-4.5, 0, 16.5), Vector3(2.5, 0, -0.6), Vector3(-4.0, 0, 0.3))
	p.add_point(Vector3(-14, 0, 16.4), Vector3(4, 0, 0), Vector3(-6, 0, 0))
	p.add_point(Vector3(-34, 0, 13.9), Vector3(6, 0, 1.0), Vector3(-9, 0, -1.6))
	p.add_point(Vector3(-64, 0, 6.4), Vector3(9, 0, 2.4))
	var largo := p.get_baked_length()
	var d := 0.0
	var v := 0.0
	while d < largo - 0.5:
		var dt := await cuadro()
		v = minf(v + dt * 1.9, 9.5)
		d += v * dt
		var q := p.sample_baked(minf(d, largo))
		var w := p.sample_baked(minf(d + 0.6, largo))
		c.position = Vector3(q.x, mundo.altura(q.x, q.z), q.z)
		if q.distance_to(w) > 0.05:
			c.rotation.y = lerp_angle(c.rotation.y, atan2(-(w.x - q.x), -(w.z - q.z)), 1.0 - exp(-dt * 4.0))
		_barrer()
		if j.puede_mirar == false:
			var m := c.global_position + Vector3(0, 1.1, 0)
			var ang := j._angulos(m)
			j.yaw = lerp_angle(j.yaw, ang.x, 1.0 - exp(-dt * 3.0))
			j.pitch = lerpf(j.pitch, ang.y, 1.0 - exp(-dt * 3.0))
	c.visible = false
	for a in orilla:
		a.queue_free()
	orilla.clear()


func plano(n: int) -> void:
	var c: Vector2 = mundo.CLARO
	if dir.args.has("orilla"):
		_a_la_orilla()
		faros = _faros(mundo.camioneta, 26.0, 34.0)
		var r := str(dir.args.orilla).split_floats(",")
		mundo.camioneta.position = suelo(r[0], r[1])
		mundo.camioneta.rotation.y = deg_to_rad(r[2])
		j.colocar(mundo.CAMION.x + 0.10, mundo.CAMION.y + 3.25, mundo.camioneta.position + Vector3(0, 1.1, 0))
		_barrer()
	elif dir.args.has("ronda"):
		q = quien_en(-0.7, -1.9)
		q.callar()
		q.rotation.y = deg_to_rad(200)
		j.colocar(-2.6, -5.6, q.position + Vector3(0, 1.0, 0), 0.92)
		if dir.args.ronda == "1":
			j.camara_arriba = true
			j.nocturna = true
			j._cam_t = 1.0
	elif dir.args.has("mano"):
		_despedida()
		_mano_propia()
	elif n == 15:
		j.colocar(c.x + 0.6, c.y + 3.0, suelo(c.x + 0.1, c.y - 2.6, 0.25), 1.62)
		j.fov = 66.0
		j.cam.fov = 66.0
	else:
		var v := otra.to_global(Vector3(-0.36, 1.33, -0.24))
		var o := otra.to_global(Vector3(-1.50, 0, -0.50))
		j.colocar(o.x, o.z, v, 1.52)
		j.fov = 44.0
		j.cam.fov = 44.0
		j.encender(false, false)
