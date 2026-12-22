extends Escena
## El reloj. 4:00:57, 58, 59, 00. El minuto no cambió.

var dee: Actor


func _init() -> void:
	conjunto = "campamento"


func preparar() -> void:
	mundo.luz("noche")
	mundo.fuego(0.05)
	mundo.luz_gas.visible = false
	RenderingServer.global_shader_parameter_set("viento", 0.0)
	var c: Vector2 = mundo.CLARO
	dee = actor("dee", "mejor_lugar", c.x - 0.10, c.y - 0.45, deg_to_rad(5), "dormida")
	dee.respirar(0.006)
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
	await esperar(2.0)
	ui.velo.color.a = 1.0
	j.levantar_reloj(false)
	await esperar(1.6)
	if dir.hasta() > 8:      # el juego completo sigue: aquí solo va el título
		await _titulo()
	else:
		await _final()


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
	var marco := TextureRect.new()
	marco.texture = Reloj.textura
	marco.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	marco.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	marco.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	marco.offset_left = -92
	marco.offset_right = 92
	marco.offset_top = -210
	marco.offset_bottom = -90
	marco.modulate = Color(0.62, 0.62, 0.58)
	ui.add_child(marco)
	var suena := func(_s: int): Sonido.efecto("tic", 0.35, null, 0.0)
	Reloj.segundo.connect(suena)
	if dir.piloto:
		await esperar(62.0)
		assert(Reloj.texto().begins_with("4:00:"), "el minuto cambió en la pantalla final")
	else:
		await esperar(4.0)
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		var b := ui.boton(ui, Textos.ui("al_menu"), func():
			get_tree().reload_current_scene(), 34)
		b.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
		b.position += Vector2(60, -80)
		b.modulate.a = 0.75
		await get_tree().create_timer(1e8).timeout
	Reloj.segundo.disconnect(suena)
	Reloj.minuto_trabado = false


func _exit_tree() -> void:
	Reloj.minuto_trabado = false


func plano(_n: int) -> void:
	Reloj.andando = false
	Reloj.poner(4, 0, 59.0)
	if dir.args.has("cero"):
		Reloj.poner(4, 0, 0.0)
	j.levantar_reloj(true)
	j._brazo_t = 1.0
	j.encarar(j.cam.global_position + Vector3(0.15, -0.35, -1.0))


func _final_listo() -> void:
	pass
