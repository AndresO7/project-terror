class_name Director
extends Node3D
## Avanza por las trece escenas (la demo son las primeras ocho). Argumentos después de «--»:
##   --escena=N      empieza en esa escena
##   --hasta=N       termina en esa escena; --hasta=8 es la demo
##   --autopiloto    juega solo, acelerado, y termina con código 0 si todo se completó
##   --captura=NN    guarda capturas/plano-NN.png (acepta varios: 01,04,11)

const TODAS := 13
const DEMO := 8
var ui: Interfaz
var j: Jugador
var escena: Escena
var conjuntos := {}
var actual := ""
var numero := 0
var datos := {"postura": "jugador_brazo", "canasta": [], "vendido": 0, "blancos": 0}   ## lo que pasa de una escena a otra
var args := {}
var jugando := false
var piloto: Node


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	randomize()
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=")
		args[kv[0]] = kv[1] if kv.size() > 1 else ""
	get_window().size_changed.connect(_resolucion)
	_resolucion()
	ui = (load("res://escenas/interfaz.tscn") as PackedScene).instantiate()
	add_child(ui)
	j = (load("res://escenas/jugador.tscn") as PackedScene).instantiate()
	j.ui = ui
	j.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(j)
	Partida.activa = not (args.has("captura") or args.has("pantalla") or (args.has("autopiloto") and not args.has("guardar")))
	Opciones.cambio.connect(_resolucion)
	if args.has("captura"):
		_capturar.call_deferred()
	elif args.has("pantalla"):
		_pantalla.call_deferred()
	elif args.has("autopiloto"):
		piloto = (load("res://pruebas/autopiloto.gd") as GDScript).new()
		piloto.dir = self
		add_child(piloto)
		jugar_desde.call_deferred(int(args.get("escena", "1")))
	elif args.has("escena"):
		_modo_ventana()
		jugar_desde.call_deferred(int(args.escena))
	else:
		_modo_ventana()
		_menu.call_deferred()


## El 3D se dibuja a unas 480 líneas y se agranda en píxeles enteros, como una consola de la época. La interfaz va aparte.
func _resolucion() -> void:
	var v := get_viewport()
	v.scaling_3d_mode = Viewport.SCALING_3D_MODE_NEAREST
	var k := maxi(1, roundi(get_window().size.y / [940.0, 470.0, 320.0][Opciones.imagen]))
	v.scaling_3d_scale = 1.0 / float(args.get("pixel", k))


func _modo_ventana() -> void:
	if not Opciones.completa:
		get_window().mode = Window.MODE_WINDOWED


# ------------------------------------------------------------ menú
func _menu() -> void:
	jugando = false
	get_tree().paused = false
	await cargar(4, false)            # el campamento de noche, detrás del título
	escena.queue_free()
	escena = null
	var m := usar_conjunto("campamento")
	m.luz("noche")
	m.visible = true
	j.mundo = m
	j.colocar(2.6, 3.0, Vector3(-3.0, 0.9, -7.0))
	j.congelar()
	j.puede_reloj = false
	j.puede_linterna = false
	j.encender(false, false)
	m.fuego(1.0)
	Sonido.escenario({"viento": 0.35, "grillos": 0.3, "fogata": 0.35}, 1.0)
	ui.mirilla(false)
	ui.velo.color.a = 1.0
	ui.menu_principal(func(n: int):
		ui.quitar_menu()
		if n == Partida.escena and n > 1:
			datos.merge(Partida.datos, true)
		jugar_desde(n))
	await ui.fundir(0.35, 1.6)


func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_cancel") and jugando and piloto == null:
		if not get_tree().paused:
			get_tree().paused = true
			ui.menu_pausa(_seguir, func():
				get_tree().paused = false
				get_tree().reload_current_scene())
		else:
			_seguir()
		get_viewport().set_input_as_handled()


func _seguir() -> void:
	ui.quitar_menu()
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


# ------------------------------------------------------------ escenas
func usar_conjunto(nombre: String) -> Mundo:
	if actual != nombre:
		if conjuntos.has(actual):
			remove_child(conjuntos[actual])
		if not conjuntos.has(nombre):
			var m: Mundo = (load("res://guiones/conjunto_%s.gd" % nombre) as GDScript).new()
			m.name = nombre
			m.process_mode = Node.PROCESS_MODE_PAUSABLE
			add_child(m)
			var antes := Time.get_ticks_msec()
			m.armar()
			if args.has("medir"):
				print("MEDIR armar %s: %d ms, a los %d ms de abrir" % [nombre, Time.get_ticks_msec() - antes, antes])
			conjuntos[nombre] = m
		else:
			add_child(conjuntos[nombre])
		actual = nombre
	var c: Mundo = conjuntos[nombre]
	c.calmar()
	c.reponer()
	return c


func cargar(n: int, con_velo := true) -> void:
	numero = n
	if con_velo:
		ui.velo.color.a = 1.0
	if escena:
		escena.queue_free()
		escena = null
		await get_tree().process_frame
	var e := (load("res://escenas/escena_%d.tscn" % n) as PackedScene).instantiate() as Escena
	if e == null:
		printerr("La escena %d no carga" % n)
		get_tree().quit(1)
		await get_tree().create_timer(5.0).timeout
	e.dir = self
	e.ui = ui
	e.j = j
	e.process_mode = Node.PROCESS_MODE_PAUSABLE
	e.mundo = usar_conjunto(e.conjunto)
	j.mundo = e.mundo
	j.cam.far = e.mundo.lejos
	j.velocidad = 1.75
	j.puede_apurar = true
	j.parpado(0.0)
	j.apagar_color(0.0)
	j.pesadez = 0.0
	j.captura_arrastre = false
	j.reloj_arriba = false
	j.puede_reloj = true
	j.puede_usar = true
	j.puede_linterna = true
	j.encender(false, false)
	j.congelar(false)
	j.nocturna = false
	j.filtro.set_shader_parameter("aumento", 13.0)
	j.pila = 1.0
	j.pilas = 2
	j.puede_camara = true
	j.puede_aguantar = true
	j.pila_linterna = 1.0
	j.cansancio = 0.0
	j.tieso = false
	j.dar_camara(n > 4)              # Dee la presta al final de la escena 4
	ui.reproduce = false
	ui.hora_video = -1.0
	RenderingServer.global_shader_parameter_set("viento", 1.0)
	escena = e
	add_child(e)
	await e.preparar()


## Cambia de lugar dentro de una misma escena (la 3 va del bosque al puesto y vuelve).
func mudar(nombre: String) -> void:
	escena.mundo = usar_conjunto(nombre)
	escena.conjunto = nombre
	j.mundo = escena.mundo
	j.cam.far = escena.mundo.lejos


func jugar_desde(n: int) -> void:
	jugando = true
	if piloto == null:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	var noche := -1
	for i in range(clampi(n, 1, TODAS), hasta() + 1):
		await cargar(i)
		Partida.guardar(i, datos)
		if piloto:
			piloto.empieza(i)
		var k: int = Partida.noche_de(i)
		if k != noche and i > 1 and Partida.NOCHES[k] == i:      # la primera ya tiene su fecha
			var t: Array = Textos.d.noches[k]
			ui.velo.color.a = 1.0
			await ui.tarjeta(t[0], t[1])
		noche = k
		await escena.jugar()
		if piloto:
			piloto.termina(i)
	jugando = false
	Partida.terminar()
	if piloto:
		piloto.fin()


## La última escena que se juega: la demo exportada (o --hasta=8) termina con el reloj.
func hasta() -> int:
	return clampi(int(args.get("hasta", str(DEMO if OS.has_feature("demo") else TODAS))), 1, TODAS)


# ------------------------------------------------------------ capturas
const PLANOS := {1: 1, 2: 1, 3: 2, 4: 3, 5: 4, 6: 5, 7: 5, 8: 6, 9: 6, 10: 7, 11: 7, 12: 8, 13: 9, 14: 9, 15: 10, 16: 10, 17: 11, 18: 12, 19: 13, 20: 13}

## --pantalla=menu|noches|opciones|pausa|final|tarjeta : guarda esa pantalla en --salida
func _pantalla() -> void:
	get_window().mode = Window.MODE_WINDOWED
	var res := String(args.get("res", "1920x1080")).split("x")
	get_window().size = Vector2i(int(res[0]), int(res[1]))
	var cual := String(args.pantalla)
	if cual == "final":
		await cargar(8, false)
		ui.velo.color.a = 1.0
		Reloj.poner(4, 0, 57.0)
		Reloj.minuto_trabado = true
		escena._final()
		await get_tree().create_timer(9.0).timeout
	else:
		await _menu()
		if cual == "noches":
			Partida.llegado = 10
			Partida.escena = 9
			ui.menu_noches(func(_n): pass)
		elif cual == "seguir":
			Partida.llegado = 10
			Partida.escena = 10
			ui.menu_principal(func(_n): pass)
		elif cual == "tarjeta":
			ui.quitar_menu()
			ui.velo.color.a = 1.0
			ui.tarjeta(Textos.d.noches[6][0], Textos.d.noches[6][1], 9.0)
			await get_tree().create_timer(1.0).timeout
		elif cual == "opciones":
			ui.menu_opciones(func(): pass)
		elif cual == "pausa":
			ui.menu_pausa(func(): pass, func(): pass)
	for i in 3:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(String(args.get("salida", "res://capturas/pantalla-%s.png" % cual)))
	print("CAPTURA pantalla ", cual)
	OS.kill(OS.get_process_id())


func _ojo(n: int) -> void:
	var v := String(args.ojo).split(",")
	var m: Mundo = escena.mundo
	if args.has("luz"):
		m.luz(String(args.luz))
	j.set_process(false)
	j.brazo.visible = false
	var o := Vector3(float(v[0]), float(v[1]) + m.altura(float(v[0]), float(v[2])), float(v[2]))
	j.cam.global_transform = Transform3D(Basis.IDENTITY, o).looking_at(Vector3(float(v[3]), float(v[4]), float(v[5])))
	if v.size() > 6:
		j.cam.fov = float(v[6])
	print("OJO plano ", n, " en ", o)


func _capturar() -> void:
	seed(4)
	get_window().mode = Window.MODE_WINDOWED
	var res := String(args.get("res", "1920x1080")).split("x")
	get_window().size = Vector2i(int(res[0]), int(res[1]))
	await get_tree().process_frame
	ui.velo.color.a = 0.0
	ui.mirilla(false)
	for t in String(args.captura).split(","):
		var n := int(t)
		await cargar(PLANOS[n], false)
		j.congelar()
		await escena.plano(n)
		if args.has("ojo"):      # --ojo=x,y,z,mx,my,mz[,fov]: mirar desde donde sea, para revisar el escenario
			_ojo(n)
		ui.avisar("")
		ui.velo.color.a = 0.0
		for p in escena.find_children("*", "GPUParticles3D", true, false):
			(p as GPUParticles3D).request_particles_process(3.0)
		for i in int(args.get("cuadros", "5")):
			await RenderingServer.frame_post_draw
		var im := get_viewport().get_texture().get_image()
		var ruta := String(args.get("salida", "res://capturas/plano-%02d.png"))
		if "%" in ruta:
			ruta = ruta % n
		im.convert(Image.FORMAT_RGB8)
		im.save_png(ruta)
		print("CAPTURA ", ruta, " ", im.get_size(), " · ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), " triángulos, ",
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " llamadas de dibujo")
	OS.kill(OS.get_process_id())      # con lavapipe la salida normal a veces se cuelga
