extends Escena
## Todavía son las cuatro. Por primera vez es verdad.

var fila := {}
var dee: Actor
var mano: Node3D
var mia: Node3D             ## la cama que sobra
var _fuego: AudioStreamPlayer3D


func _init() -> void:
	conjunto = "campamento"


func preparar() -> void:
	mundo.luz("dia_enorme")
	mundo.fuego(0.0)
	mundo.luz_gas.visible = false
	mundo.mesa.visible = false
	mundo.camioneta.visible = false
	RenderingServer.global_shader_parameter_set("viento", 0.0)      # las hojas quietas
	Reloj.andando = true
	Reloj.minuto_trabado = true
	Reloj.poner(4, 0, 12.0)
	fila = durmientes(mundo.CLARO)
	dee = fila["dee"]
	if dir.args.has("codo"):
		dee.poner_pose("codo_tapada")
	dee.respirar(0.007)
	dee.cara("despierta")
	mia = tender_cama(mundo.CLARO.x + LUGAR_LIBRE.x, mundo.CLARO.y + LUGAR_LIBRE.y, deg_to_rad(5.0))


func jugar() -> void:
	var c: Vector2 = mundo.CLARO
	Sonido.escenario({"pajaros": 0.34}, 0.6)
	j.colocar(-3.0, -10.8, dee.cabeza.global_position)
	j.velocidad = 3.1
	ui.mirilla(true)
	await ui.fundir(0.0, 0.7)
	piloto_ruta.assign([suelo(-3.0, -13.6), suelo(c.x + 0.9, c.y + 2.0)])
	while Vector2(j.position.x - dee.global_position.x, j.position.z - dee.global_position.z).length() > 3.3:
		await cuadro()
	piloto_ruta.clear()
	await _la_pregunta()
	await _se_acuesta()
	await _a_tientas()
	await _la_taza()
	await _final()


func _la_pregunta() -> void:
	j.congelar()
	j.puede_reloj = false
	j.puede_linterna = false
	var cab := dee.cabeza.global_position
	j.fov = 58.0
	j.deslizar(cab.x + 0.62, cab.z + 0.72, 1.1)
	j.bajar_ojos(0.80, 1.1)
	await j.mirar_a(cab, 1.1)
	Sonido.callar_ambientes(1.5)
	await esperar(0.7)
	dee.girar_cabeza(-8, 10)
	await ui.decir("e9_quehora")
	await esperar(0.5)
	# quería decirle otra cosa
	j.levantar_reloj(true)
	await j.mirar_a(j.cam.global_position + Vector3(-0.25, -0.40, -1.0), 0.9)
	Reloj.poner(4, 0, 56.6)
	for i in 4:
		await Reloj.segundo
		Sonido.efecto("tic", 0.7, null, 0.0)
	assert(Reloj.texto() == "4:00:00", "el minuto cambió: " + Reloj.texto())
	await esperar(1.6)
	j.levantar_reloj(false)
	await j.mirar_a(cab, 0.9)
	await esperar(0.7)
	await ui.elegir("e9_todavia")
	await esperar(0.7)
	dee.cara("sonrisa")
	await ui.decir("e9_quebueno")
	await esperar(0.5)


## Cierra los ojos, y el bosque entero se acuesta con ella.
func _se_acuesta() -> void:
	ui.mirilla(false)
	await j.parpadear(1.0, 0.22)
	dee.poner_pose("arropada")
	dee.girar_cabeza(0, 0)
	dee.cara("dormida")
	Sonido.efecto("musgo", 0.5)
	Sonido.efecto("cobija_2", 0.5)
	await esperar(0.3)
	await j.parpadear(0.0, 0.4)
	await esperar(1.6)
	Sonido.efecto("se_acuesta", 0.85, null, 0.0)
	# unos pasos atrás, para que quepan los cinco y los árboles
	var cab := dee.cabeza.global_position
	j.fov = 80.0
	j.deslizar(cab.x + 0.4, cab.z + 3.4, 2.8)
	j.bajar_ojos(1.5, 2.4)
	j.mirar_a(cab + Vector3(-0.6, 2.6, -4.0), 2.8)
	# despacio primero, y después con todo su peso
	var tw := create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw.tween_method(func(v: float): mundo.aire.tumba = v, 0.0, 1.0, 5.4)
	await esperar(2.6)
	# y a todos, árboles y gente, alguien les sube la noche
	Sonido.efecto("cobija_1", 1.0, null, 0.0)
	_noche_encima(3.0)
	await esperar(2.0)
	Sonido.efecto("cobija_3", 0.9, null, 0.0)
	var tw2 := create_tween()
	tw2.tween_method(func(v: float):
		j.apagar_color(v)
		Contorno.ganancia(0.27 * (1.0 - v)), 0.0, 1.0, 0.9)
	await tw2.finished
	ui.velo.color.a = 1.0


var _manta: MeshInstance3D
## El borde de una cobija, grande como el cielo, que sube desde los pies.
func _noche_encima(dur: float) -> void:
	_manta = MeshInstance3D.new()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 40
	for i in n + 1:
		var x := -1.1 + 2.2 * i / n
		var y := 0.030 * sin(x * 5.0 + 0.6) + 0.012 * sin(x * 17.0)
		for f in [[y, 0.055, 0.0], [y - 0.035, 0.040, 0.06], [y - 0.05, 0.014, 0.10], [y - 1.6, 0.004, 1.6]]:
			var c: float = f[1] * (0.75 + 0.35 * sin(x * 11.0 + f[2]))
			st.set_color(Color(c, c * 0.93, c * 1.05))
			st.add_vertex(Vector3(x, f[0], 0))
	for i in n:
		for k in 3:
			var a := i * 4 + k
			for q in [a, a + 4, a + 1, a + 1, a + 4, a + 5]:
				st.add_index(q)
	_manta.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = false
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.disable_fog = true
	_manta.material_override = m
	_manta.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_manta.layers = Reflejo.CAPA_FUERA
	j.cam.add_child(_manta)
	tree_exiting.connect(func(): if is_instance_valid(_manta): _manta.queue_free())
	_manta.position = Vector3(0, -0.62, -0.45)
	var tw := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(_manta, "position:y", -0.16, dur * 0.42)
	tw.tween_interval(dur * 0.14)
	tw.tween_property(_manta, "position:y", 0.55, dur * 0.44)


## A tientas: solo el sonido de las brasas dice dónde está la fogata.
func _a_tientas() -> void:
	mundo.luz("ciega")
	mundo.orilla_.visible = false      # no queda ni una ventana
	mundo.aire.tumba = 0.0
	mundo.aire.respira = 1.0
	mundo.brasas = 0.035
	mundo.fuego(0.0)
	j.apagar_color(0.0)
	for k in fila:
		fila[k].queue_free()
	fila.clear()
	mia.queue_free()
	if is_instance_valid(_manta):
		_manta.queue_free()
	await esperar(3.6)
	Sonido.escenario({"aliento": 0.55}, 5.0)
	_fuego = fuente("fogata", mundo.fogata, 1.4, 60.0)
	j.colocar(-3.4, -7.6, suelo(-6.0, -12.0, 1.4))
	j.velocidad = 1.5
	j.congelar(false)
	j.puede_apurar = false
	_puede_click = true
	ui.mirilla(false)
	await ui.fundir(0.0, 1.2)
	piloto_ruta.assign([suelo(-2.4, -5.2), suelo(-0.6, -2.0)])
	var cafetera := Materiales.pieza("cocina", "cafetera")
	poner(cafetera, 0.18, -0.78, 0.6)
	var it := Interactivo.crear(self, suelo(0.1, -0.5, 0.15), Textos.ui("servirse"), 2.0, 50.0)
	var usado := [false]
	it.usado.connect(func(): usado[0] = true)
	while not usado[0]:
		await cuadro()
		var d := Vector2(j.position.x, j.position.z).length()
		mundo.brasas = lerpf(0.30, 0.035, clampf((d - 1.2) / 5.0, 0.0, 1.0))
		piloto_meta = it if piloto_ruta.is_empty() else null
	piloto_meta = null
	it.quitar()
	_puede_click = false


var _puede_click := false
func _unhandled_input(e: InputEvent) -> void:
	# la linterna hace clic y no prende
	if _puede_click and e.is_action_pressed("linterna"):
		Sonido.efecto("linterna", 0.5)


func _la_taza() -> void:
	j.congelar()
	j.deslizar(-0.10, -1.45, 1.2)
	j.bajar_ojos(0.95, 1.2)
	await j.mirar_a(Vector3(0.45, 0.30, 0.1), 1.2)
	Sonido.efecto("servir", 0.5, null, 0.0)
	await esperar(2.6)
	_poner_taza()
	var fin := mano.position
	mano.position = fin + Vector3(0.10, -0.26, 0.10)
	create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT).tween_property(mano, "position", fin, 1.6)
	create_tween().tween_property(mundo, "brasas", 0.55, 2.5)
	Sonido.efecto("tela", 0.2)
	await esperar(5.5)


func _poner_taza() -> void:
	mano = Node3D.new()
	j.cam.add_child(mano)
	tree_exiting.connect(mano.queue_free)
	var m := Materiales.modelo("mano_taza")
	mano.add_child(m)
	m.basis = Basis(Vector3.UP, 1.72) * Basis(Vector3.BACK, -PI / 2)      # el pulgar arriba, los dedos hacia el otro lado
	var ag: Node3D = m.find_child("agarre", true, false)
	m.position -= mano.to_local(ag.global_position)
	var t := Materiales.pieza("cocina", "taza_clara")
	mano.add_child(t)
	t.position = Vector3(0, -0.045, 0)
	t.rotation.y = 2.4
	t.add_child(Materiales.pieza("cocina", "cafe"))
	mano.position = Vector3(-0.015, -0.080, -0.27)
	mano.rotation = Vector3(0.22, 0.0, 0.06)
	# lo que alumbran las brasas, de cerca
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.42, 0.18)
	l.light_energy = 0.8
	l.omni_range = 0.9
	mano.add_child(l)
	l.position = Vector3(-0.34, 0.16, 0.10)
	var v := vapor(mano.global_position + Vector3(0, 0.05, 0), 0.035, 0.20, Color(0.42, 0.24, 0.14, 0.10), 18)
	v.reparent(mano)


func _final() -> void:
	ui.centro.add_theme_font_size_override("font_size", 46)
	await ui.titulo(Textos.d.fin_todo, 0.1, 1.6, 0.0)
	await esperar(3.5)
	create_tween().tween_property(mundo, "brasas", 0.16, 7.0)
	await esperar(4.0)
	await _te_tapan()
	ui.velo.color.a = 1.0
	await esperar(1.5)
	await reloj_final()


## Los ojos se cierran un momento. Al abrirlos ya está acostado, y alguien le sube la cobija.
## Las cuatro notas de siempre, y esta vez la que faltaba.
func _te_tapan() -> void:
	await j.parpadear(1.0, 1.5)
	await esperar(0.8)
	_acostado_junto_al_fuego()
	create_tween().tween_property(mundo, "brasas", 0.60, 3.5)
	await j.parpadear(0.16, 1.8)
	await esperar(1.0)
	Sonido.efecto("descalzo_2", 0.35, j.global_position + Vector3(0.6, 0, 1.4))
	await esperar(0.9)
	Sonido.efecto("tarareo_fin", 0.75, null, 0.0)
	await subir_cobija(4.4, true)
	await esperar(2.2)
	await j.parpadear(1.0, 2.6)


func _acostado_junto_al_fuego() -> void:
	if is_instance_valid(mano):
		mano.queue_free()
	j.fov = 62.0
	j.colocar(-1.05, -1.35, Vector3(0.1, 0.26, 0.0), 0.20)


func plano(n: int) -> void:
	if dir.args.has("tumba"):       # el bosque a medio acostar: --captura=19 --tumba=0.5
		var d := dee.cabeza.global_position
		mundo.aire.tumba = float(dir.args.tumba)
		dee.poner_pose("arropada")
		dee.cara("dormida")
		j.colocar(d.x + 0.4, d.z + 3.4, d + Vector3(-0.6, 2.6, -4.0), 1.5)
		j.fov = 80.0
		j.cam.fov = 80.0
		if dir.args.has("manta"):
			_noche_encima(0.01)
			await get_tree().process_frame
			await get_tree().process_frame
			create_tween().tween_property(_manta, "position:y", float(dir.args.manta), 0.0)
	elif n == 19:
		var cab := dee.cabeza.global_position
		j.colocar(cab.x + 0.62, cab.z + 0.62, cab + Vector3(-0.06, -0.04, 0.06), 0.80)
		j.fov = 48.0
		j.cam.fov = 48.0
	else:
		mundo.luz("ciega")
		mundo.orilla_.visible = false
		mundo.fuego(0.0)
		mundo.brasas = 0.55
		if dir.args.has("tapan"):
			mundo.brasas = 0.6
			_acostado_junto_al_fuego()
			subir_cobija(0.01, true)
			return
		j.colocar(-0.10, -1.45, Vector3(0.45, 0.30, 0.1), 0.95)
		_poner_taza()


func _exit_tree() -> void:
	Reloj.minuto_trabado = false
	j.fov = 66.0
