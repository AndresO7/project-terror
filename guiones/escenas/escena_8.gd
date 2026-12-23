extends Escena
## El reloj. 4:00:57, 58, 59, 00. El minuto no cambió.

var dee: Actor
var q: Quien


func _init() -> void:
	conjunto = "campamento"


func preparar() -> void:
	mundo.luz("noche")
	mundo.fuego(0.05)
	mundo.luz_gas.visible = false
	RenderingServer.global_shader_parameter_set("viento", 0.0)
	var c: Vector2 = mundo.CLARO
	dee = tapado("dee", c.x - 0.10, c.y - 0.45, deg_to_rad(5))
	contorno(c.x - 0.10, c.y - 0.45, deg_to_rad(5)).mostrar("mejor_lugar", 1.0, 11)
	_colocar()


func _colocar() -> void:
	var cab := dee.cabeza.global_position
	j.colocar(cab.x + 0.85, cab.z + 0.62, cab + Vector3(-0.02, -0.04, 0.10), 0.88)
	j.fov = 60.0
	j.cam.fov = 60.0
	j.encender(true, false)
	j.congelar()
	j.puede_reloj = false
	j.puede_linterna = false
	j.puede_camara = false


func jugar() -> void:
	Sonido.callar_ambientes(0.3)
	ui.mirilla(false)
	Reloj.andando = false
	Reloj.poner(4, 0, 55.0)
	Reloj.minuto_trabado = true
	ui.velo.color.a = 0.0
	await esperar(1.2)
	# levanta la muñeca sin que nadie se lo pida
	j.levantar_reloj(true)
	await j.mirar_a(j.cam.global_position + Vector3(0.15, -0.35, -1.0), 1.1)
	Reloj.poner(4, 0, 57.0)
	Reloj.andando = true
	Sonido.efecto("tic", 0.7)
	var dado := 0
	while dado < 3:
		await Reloj.segundo
		dado += 1
		Sonido.efecto("tic", 0.7, null, 0.0)
	assert(Reloj.texto() == "4:00:00", "el minuto cambió: " + Reloj.texto())
	await esperar(1.6)
	await _se_prende()
	ui.velo.color.a = 1.0
	j.subir_camara(false, false)
	j._cam_t = 0.0
	j.levantar_reloj(false)
	await esperar(2.4)
	if dir.hasta() > 8:      # el juego completo sigue: aquí solo va el título
		await _titulo()
	else:
		await _final()


## Se va la luz. Alguien respira. La cámara se prende sola.
func _se_prende() -> void:
	Sonido.efecto("clic", 0.3, null, 0.0)
	j.encender(false, false)
	mundo.fuego(0.0)
	await esperar(0.9)
	Sonido.ambiente("respira_quien", 0.75, 0.5)
	await esperar(1.5)
	_poner_cara()
	j.nocturna = true
	j.subir_camara(true)
	Sonido.efecto("visor_prende", 0.45, null, 0.0)
	j.mirar_a(_cara(), 0.5)
	# escucha, con los ojos cerrados
	await esperar(2.5)
	Sonido.ambiente("respira_quien", 0.0, 0.05)
	await esperar(0.75)
	q.cara("vacia")
	create_tween().tween_property(q, "global_position", q.global_position + (j.cam.global_position - _cara()) * 0.34, 0.30).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	await esperar(0.30)
	susto("golpe", 1.0)
	await esperar(0.16)
	j.falla = 1.0
	await esperar(0.12)


## Inclinado sobre quien juega, a medio metro.
func _poner_cara() -> void:
	var f := Vector3(-sin(j.yaw), 0, -cos(j.yaw))
	var ojo := j.global_position + Vector3(0, j.ojos, 0)
	q = quien_en(j.position.x + f.x, j.position.z + f.z, "tapa")
	q.callar()
	q.rotation.y = atan2(f.x, f.z)
	q._hombro = 0.55
	var donde := ojo + f * float(dir.args.get("lejos", "0.50")) + Vector3(0, 0.03, 0)
	for i in 3:       # la cabeza gira alrededor del cuello: hay que encontrarle la cara
		q.global_position += donde - _cara()
		q.voltear_hacia(q.cabeza.global_position + (ojo - _cara()) * 9.0)
		q._girar_la_cabeza(9.0)


func _cara() -> Vector3:
	return q.cabeza.global_transform * Vector3(0, 0.035, -0.09)


func _titulo() -> void:
	ui.centro.add_theme_font_size_override("font_size", 78)
	await ui.titulo(Textos.d.titulo, 2.6, 1.2, 1.0)
	ui.limpiar_centro()
	await esperar(0.8)
	Reloj.minuto_trabado = false


func _final() -> void:
	ui.centro.add_theme_font_size_override("font_size", 78)
	await ui.titulo(Textos.d.titulo, 0.1, 1.2, 0.0)
	await esperar(3.0)
	ui.sub_centro.text = Textos.d.fin
	# el reloj sigue contando segundos y el minuto sigue sin cambiar
	await reloj_final()


func _exit_tree() -> void:
	Reloj.minuto_trabado = false


func plano(_n: int) -> void:
	Reloj.andando = false
	if dir.args.has("cara"):
		Reloj.poner(4, 0, 0.0)
		j.encender(false, false)
		mundo.fuego(0.0)
		_poner_cara()
		q.cara(dir.args.cara)
		j.nocturna = true
		j.camara_arriba = true
		j._cam_t = 1.0
		j.encarar(_cara())
		return
	Reloj.poner(4, 0, 59.0)
	if dir.args.has("cero"):
		Reloj.poner(4, 0, 0.0)
	j.levantar_reloj(true)
	j._brazo_t = 1.0
	j.encarar(j.cam.global_position + Vector3(0.15, -0.35, -1.0))


func _final_listo() -> void:
	pass
