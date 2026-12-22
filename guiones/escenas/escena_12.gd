extends Escena
## La cresta. Se hace de día al llegar, y abajo está todo. Ningún texto dice qué es.


func _init() -> void:
	conjunto = "cresta"


func preparar() -> void:
	mundo.de_dia(0.0)
	mundo.aire.respira = 1.2
	Reloj.andando = true
	Reloj.minuto_trabado = false
	Reloj.poner(3, 59, 24.0)
	RenderingServer.global_shader_parameter_set("viento", 1.0)


func jugar() -> void:
	Sonido.escenario({"aliento": 0.85, "viento": 0.40}, 1.0)
	j.colocar(1.6, 13.6, suelo(0.2, 4.0, 1.2))
	j.encender(true, false)
	ui.mirilla(true)
	await ui.fundir(0.0, 1.6)
	piloto_ruta.assign([suelo(-0.6, 8.2), suelo(0.3, 3.2), suelo(0.0, -1.2)])
	while j.position.z > 2.6:
		await cuadro()
	await _amanece()
	await _mirar()
	await _el_reloj()
	# por única vez se puede correr
	j.velocidad = 3.1
	var it := Interactivo.crear(self, suelo(0.0, 4.4, 0.9), Textos.ui("bajar"), 6.0, 34.0)
	piloto_meta = it
	await it.usado
	piloto_meta = null
	it.quitar()
	j.congelar()
	ui.fundir(1.0, 0.5)
	for i in 9:
		Sonido.efecto("%s_%d" % ["paso_roca" if i < 4 else "paso", randi_range(1, 3)], 0.5)
		await esperar(0.27)


func _amanece() -> void:
	# el soplo se corta: lo que respiraba ya no está respirando ahí
	Sonido.callar_ambientes(0.5)
	mundo.aire.respira = 0.0
	j.encender(false, false)
	var tw := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_method(mundo.de_dia, 0.0, 1.0, 3.4)
	await tw.finished
	Sonido.ambiente("pajaros", 0.30, 4.0)


## Espera a que se mire hacia abajo, un rato largo.
func _mirar() -> void:
	var visto := 0.0
	var t := 0.0
	piloto_mira = Vector3(40, mundo.altura(40, -950), -950)
	while visto < 9.0 and t < 75.0:
		var dt := await cuadro()
		t += dt
		var f := -j.cam.global_basis.z
		if j.position.z < 1.4 and Vector2(f.x, f.z).normalized().dot(Vector2(0, -1)) > 0.72 and f.y < 0.12:
			visto += dt
			j.fov = move_toward(j.fov, 61.0, dt * 1.2)
	piloto_mira = null
	j.fov = 66.0


## Las cuatro. Los segundos dan la vuelta y el minuto no cambia.
func _el_reloj() -> void:
	Reloj.minuto_trabado = true
	Reloj.poner(4, 0, 20.0)
	ui.avisar(Textos.ui("reloj"))
	piloto_reloj = true
	var visto := 0.0
	var t := 0.0
	while visto < 6.5:
		var dt := await cuadro()
		t += dt
		if t > 28.0 and not j.reloj_arriba:      # si no se le ocurre, el brazo sube solo
			j.levantar_reloj(true)
		if j.reloj_arriba:
			if visto == 0.0:
				Reloj.poner(4, 0, 55.4)
				ui.avisar("")
			visto += dt
		elif visto > 0.0 and visto < 6.5:
			ui.avisar(Textos.ui("reloj"))
	assert(Reloj.texto().begins_with("4:00:"), "el minuto cambió en la cresta")
	piloto_reloj = false
	j.levantar_reloj(false)
	ui.avisar("")


func plano(_n: int) -> void:
	mundo.de_dia(1.0)
	j.colocar(0.0, -0.6, Vector3(40, mundo.altura(40, -950) + 90.0, -950))


func _exit_tree() -> void:
	j.fov = 66.0
