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
	await ui.decir("e6_hoy")
	await esperar(1.0)
	await ui.fundir(1.0, 1.6)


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
	if n == 8:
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
