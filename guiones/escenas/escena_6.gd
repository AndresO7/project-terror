extends Escena
## El mejor lugar. Al entrar se apagan el viento y los insectos.

var dee: Actor
var fogata_dee: Vector2 = Vector2(-1.35, 0.35)
var dedo: Node3D
var _mano: Node3D


func _init() -> void:
	conjunto = "campamento"


func preparar() -> void:
	mundo.luz("claro")
	mundo.fuego(0.0)
	mundo.luz_gas.visible = false
	Reloj.poner(15, 20)
	var c: Vector2 = mundo.CLARO
	dee = actor("dee", "pie", c.x - 1.15, c.y - 1.2, deg_to_rad(196))
	_mano = Materiales.modelo("mano_apoyada_d")
	add_child(_mano)
	_mano.visible = false


func jugar() -> void:
	var c: Vector2 = mundo.CLARO
	Sonido.escenario({"viento": 0.5, "grillos": 0.35, "pajaros": 0.3}, 1.0)
	j.colocar(-3.0, -10.4, suelo(c.x, c.y, 0.6))
	ui.mirilla(true)
	await ui.fundir(0.0, 1.6)
	piloto_ruta = [suelo(-3.1, -13.5), suelo(c.x + 0.4, c.y + 3.2), suelo(c.x + 0.35, c.y + 1.2)]
	var dentro := false
	var it := Interactivo.crear(self, suelo(c.x + 0.25, c.y + 0.1, 0.0), Textos.ui("poner_mano"), 2.0, 40.0)
	var usado := [false]
	it.usado.connect(func(): usado[0] = true)
	while not usado[0]:
		await cuadro()
		piloto_meta = it if piloto_ruta.is_empty() else null
		var d := Vector2(j.position.x, j.position.z).distance_to(c)
		if not dentro and d < 5.2:
			dentro = true
			_callar()
		j.pesadez = 0.45 * (1.0 - mundo.suave(2.0, 5.0, d))
	piloto_meta = null
	it.quitar()
	await _tocar_musgo()
	await j.mirar_a(dee.global_position + Vector3(0, 1.45, 0), 1.1)
	await ui.decir("e6_mejor")
	# se acuesta con las botas puestas
	await j.mirar_a(dee.global_position + Vector3(0, 0.6, 0), 0.8)
	await j.parpadear(1.0, 0.28)
	dee.poner_pose("mejor_lugar")
	dee.cara("dormida")
	dee.position = suelo(c.x - 0.2, c.y - 0.9)
	dee.rotation.y = 0.0
	Sonido.efecto("musgo", 0.6)
	await esperar(0.25)
	j.encarar(dee.position + Vector3(0.1, 0.1, -0.2))
	await j.parpadear(0.0, 0.5)
	await esperar(2.6)
	await ui.fundir(1.0, 1.8)
	j.pesadez = 0.0
	RenderingServer.global_shader_parameter_set("viento", 1.0)
	await _desayuno()


func _callar() -> void:
	Sonido.callar_ambientes(0.7)
	var tw := create_tween()
	tw.tween_method(func(v: float): RenderingServer.global_shader_parameter_set("viento", v), 1.0, 0.0, 0.7)


func _tocar_musgo() -> void:
	var c: Vector2 = mundo.CLARO
	j.congelar()
	var q := suelo(c.x + 0.25, c.y + 0.1)
	var d := Vector2(j.position.x - q.x, j.position.z - q.z).normalized() * 0.46
	j.deslizar(q.x + d.x, q.z + d.y, 1.3)
	j.bajar_ojos(0.50, 1.3)
	await j.mirar_a(q, 1.3)
	_mano.visible = true
	var f := Vector3(-sin(j.yaw), 0, -cos(j.yaw))
	var alto := q - f * 0.12 + Vector3(0, 0.26, 0)
	_mano.global_position = alto - f * 0.25
	_mano.rotation = Vector3(-0.25, j.yaw + 0.1, 0)
	var tw := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(_mano, "global_position", q - f * 0.12 + Vector3(0, 0.055, 0), 1.1)
	await tw.finished
	Sonido.efecto("musgo", 0.5)
	# la mano tarda en volver
	await esperar(1.8)
	var tw2 := create_tween().set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	tw2.tween_property(_mano, "global_position", alto - f * 0.35, 3.2)
	await tw2.finished
	_mano.visible = false
	await j.bajar_ojos(Jugador.OJOS, 1.4)


# ------------------------------------------------------------ fogata, mañana siguiente
func _armar_desayuno() -> void:
	mundo.luz("manana")
	mundo.fuego(0.25)
	Reloj.poner(8, 5)
	var tr := Materiales.pieza("fogata", "asiento")
	poner(tr, fogata_dee.x - 0.02, fogata_dee.y + 0.05, deg_to_rad(110))
	dee.poner_pose("taza")
	dee.cara("neutra")
	dee.position = suelo(fogata_dee.x, fogata_dee.y, -0.06)
	dee.rotation.y = deg_to_rad(-62)
	var t := Materiales.pieza("cocina", "taza")
	dee.colgar("taza", t)
	t.add_child(Materiales.pieza("cocina", "cafe"))
	t.position = Vector3(0, -0.045, 0)
	dedo = dee.hueso("menique")
	var v := vapor(dee.hueso("taza").global_position + Vector3(0, 0.05, 0), 0.05, 0.30)
	v.name = "vapor_taza"


func _desayuno() -> void:
	_armar_desayuno()
	Sonido.escenario({"pajaros": 0.35, "viento": 0.3, "fogata": 0.22}, 1.2)
	j.congelar(false)
	j.puede_caminar = false
	j.colocar(-0.12, -0.62, dee.cabeza.global_position + Vector3(0, -0.08, 0), 1.02)
	j.limite_yaw = Vector2(j.yaw - 0.9, j.yaw + 0.9)
	await ui.fundir(0.0, 1.4)
	await esperar(0.7)
	Sonido.efecto("sorbo", 0.55, dee.cabeza.global_position)
	j.fov = 44.0
	j.mirar_a(dee.hueso("taza").global_position + Vector3(0.0, 0.07, 0), 1.6)
	await esperar(1.5)
	await ui.elegir("e6_elegancia")
	dee.girar_cabeza(-16, -22)
	await esperar(0.8)
	await ui.decir("e6_nose")
	# trata de juntarlo con los otros; se queda donde estaba
	await _juntar(0.30, 0.7)
	await _juntar(0.42, 0.9)
	await esperar(0.4)
	dee.cara("sonrisa")
	dee.girar_cabeza(8, 4)
	Sonido.efecto("risa", 0.5, dee.cabeza.global_position)
	await esperar(1.9)
	await ui.decir("e6_grabaste")
	await ui.elegir("e6_cinta")
	await _ver_la_cinta()
	await ui.decir("e6_quien")
	await ui.elegir("e6_nada")
	await esperar(0.9)
	dee.cara("sonrisa")
	await ui.decir("e6_quebueno")
	await esperar(1.1)
	await ui.decir("e6_hoy")
	await esperar(1.0)
	await ui.fundir(1.0, 1.6)


const SENTADO := Vector2(1.72, -0.55)
const CINTA := [Vector2(6.4, -8.6), Vector2(4.6, -5.4), Vector2(2.9, -2.5), Vector2(2.34, -1.36)]
var _yo: Node3D
var _dormida: Actor

## Lo que quedó grabado mientras quien juega cuidaba. La cámara no la llevaba nadie que conozcan.
func _ver_la_cinta() -> void:
	var antes := {"yaw": j.yaw, "pitch": j.pitch, "x": j.position.x, "z": j.position.z, "ojos": j.altura_ojos, "lim": j.limite_yaw, "fov": j.fov}
	Sonido.efecto("tecla_cinta", 0.6, null, 0.0)
	await ui.fundir(1.0, 0.25)
	_armar_cinta()
	Sonido.escenario({"respira_quien": 0.42, "viento": 0.12}, 0.4)
	Sonido.efecto("cinta_rapida", 0.4, null, 0.0)
	await esperar(0.9)
	j.falla = 1.0
	ui.velo.color.a = 0.0
	# avanza entre los árboles hacia la fogata, a la altura de alguien muy alto
	var o := _yo.global_position + Vector3(0, 0.95, 0)
	for k in range(1, CINTA.size()):
		var a: Vector2 = CINTA[k - 1]
		var b: Vector2 = CINTA[k]
		var dur := a.distance_to(b) / 0.78
		j.deslizar(b.x, b.y, dur)
		var t := 0.0
		var paso_ := 0.0
		while t < dur:
			var dt := await cuadro()
			t += dt
			paso_ -= dt
			ui.hora_video += dt
			if paso_ <= 0.0:
				paso_ = 0.80
				Sonido.efecto("descalzo_%d" % randi_range(1, 4), 0.4, null, 0.05)
			j.encarar(o + Vector3(0, 0.02 * sin(t * 3.9), 0))
	# llega y se queda. Pasan veinte minutos.
	var h := 4 * 3600 + 31 * 60 + 40
	for salto in [0, 47, 8 * 60 + 12, 20 * 60 + 33]:
		ui.hora_video = h + salto
		if salto:
			j.falla = 0.55
			Sonido.efecto("cinta_rapida", 0.22, null, 0.05)
		var t := 0.0
		while t < (1.5 if salto else 1.1):
			var dt := await cuadro()
			t += dt
			ui.hora_video += dt
	# una mano larga le acomoda la capucha, para que no tenga frío
	var m := _mano_larga()
	var arriba: Vector3 = m.global_position
	var en := _yo.find_child("capucha", true, false) as Node3D
	var meta: Vector3 = (en.global_position if en else o + Vector3(0, 0.20, 0))
	var tw := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(m, "global_position", meta, 2.2)
	await tw.finished
	Sonido.efecto("cobija_3", 0.35, null, 0.0)
	var tw2 := create_tween().set_trans(Tween.TRANS_SINE)
	tw2.tween_property(m, "global_position", meta + Vector3(0, -0.03, 0), 0.5)
	tw2.tween_property(m, "global_position", meta, 0.5)
	await tw2.finished
	await esperar(0.7)
	j.falla = 1.0
	Sonido.efecto("tecla_cinta", 0.6, null, 0.0)
	await esperar(0.12)
	ui.velo.color.a = 1.0
	m.queue_free()
	_yo.queue_free()
	_dormida.queue_free()
	# otra vez la mañana
	j.camara_arriba = false
	j._cam_t = 0.0
	j.nocturna = false
	ui.reproduce = false
	ui.hora_video = -1.0
	j._poner_video()
	dee.visible = true
	_armar_desayuno()
	j.colocar(antes.x, antes.z, dee.cabeza.global_position + Vector3(0, -0.08, 0), antes.ojos)
	j.limite_yaw = antes.lim
	j.fov = antes.fov
	Sonido.escenario({"pajaros": 0.35, "viento": 0.3, "fogata": 0.22}, 1.0)
	await esperar(0.8)
	await ui.fundir(0.0, 0.7)
	await esperar(0.5)


func _armar_cinta() -> void:
	mundo.luz("noche")
	mundo.fuego(0.28)
	dee.visible = false
	for n in get_children():
		if n is GPUParticles3D:
			n.visible = false
	_yo = Materiales.modelo("yo_sentado")
	poner(_yo, SENTADO.x, SENTADO.y, atan2(SENTADO.x - 0.0, SENTADO.y - 0.1))
	_dormida = actor("dee", "tabla_tapada", -0.10, -1.95, deg_to_rad(-52.0), "dormida")
	_dormida.sin_gorro()
	j.congelar()
	j.limite_yaw = Vector2(-INF, INF)
	j.colocar(CINTA[0].x, CINTA[0].y, _yo.global_position + Vector3(0, 0.95, 0), 1.98)
	j.camara_arriba = true
	j.nocturna = true
	j._cam_t = 1.0
	ui.reproduce = true
	ui.hora_video = 4 * 3600 + 31 * 60 + 8


## Solo la mano y la manga: las mismas que subían la cobija.
func _mano_larga() -> Node3D:
	var m := Materiales.modelo("cobija_pov")
	for n in m.find_children("*", "MeshInstance3D", true, false):
		var nom := String(n.name)
		n.visible = nom.ends_with("_d") and (nom.begins_with("mano") or nom.begins_with("brazo"))
	var pivote := Node3D.new()
	add_child(pivote)
	pivote.add_child(m)
	var mano := m.find_child("mano_d", true, false) as MeshInstance3D
	var c := mano.mesh.get_aabb().get_center()
	m.position = -c
	pivote.global_basis = Basis(Vector3.UP, j.yaw + PI) * Basis(Vector3.RIGHT, 0.35)
	pivote.global_position = j.cam.global_position + Vector3(cos(j.yaw), 0, -sin(j.yaw)) * 0.55 + Vector3(0, -0.10, 0)
	return pivote


func _juntar(cuanto: float, dur: float) -> void:
	var eje: Node3D = dee.hueso("eje_menique")
	var n: Vector3 = (dedo.get_parent() as Node3D).global_basis.inverse() * eje.global_basis.y
	n = n.normalized()
	var b := dedo.basis
	var tw := create_tween().set_trans(Tween.TRANS_SINE)
	var gira := func(a: float): dedo.basis = Basis(n, a) * b
	tw.tween_method(gira, 0.0, cuanto, dur)
	tw.tween_method(gira, cuanto, cuanto * 0.8, 0.12)
	tw.tween_method(gira, cuanto * 0.8, cuanto, 0.12)
	tw.tween_method(gira, cuanto, 0.0, 0.16)
	await tw.finished
	await esperar(0.35)


func plano(n: int) -> void:
	var c: Vector2 = mundo.CLARO
	if dir.args.has("cinta"):
		_armar_desayuno()
		_armar_cinta()
		var k := int(dir.args.cinta)
		var q: Vector2 = CINTA[mini(k, 3)]
		j.colocar(q.x, q.y, _yo.global_position + Vector3(0, 0.95, 0), 1.98)
		ui.hora_video = 4 * 3600 + 52 * 60 + 13
		if k > 3:
			_mano_larga().global_position = _yo.global_position + Vector3(0, 1.18, 0)
	elif n == 8:
		dee.visible = false
		RenderingServer.global_shader_parameter_set("viento", 0.0)
		j.colocar(c.x + 0.7, c.y + 6.4, suelo(c.x - 0.1, c.y - 2.2, 0.25))
		j.fov = 60.0
		j.cam.fov = 60.0
	else:
		_armar_desayuno()
		dee.cara("sonrisa")
		var tz: Vector3 = dee.hueso("taza").global_position
		j.colocar(-0.52, -0.30, tz + Vector3(-0.04, 0.055, 0), 1.06)
		j.fov = 40.0
		j.cam.fov = 40.0


func _exit_tree() -> void:
	j.fov = 66.0
