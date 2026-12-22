class_name Director
extends Node3D
## Avanza por las ocho escenas. Argumentos después de «--»:
##   --escena=N      empieza en esa escena
##   --autopiloto    juega solo, acelerado, y termina con código 0 si todo se completó
##   --captura=NN    guarda capturas/plano-NN.png (acepta varios: 01,04,11)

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
	var k := maxi(1, roundi(get_window().size.y / 470.0))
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
	ui.menu_principal(func():
		ui.quitar_menu()
		jugar_desde(1))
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
			m.armar()
			conjuntos[nombre] = m
		else:
			add_child(conjuntos[nombre])
		actual = nombre
	var c: Mundo = conjuntos[nombre]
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
	j.parpado(0.0)
	j.pesadez = 0.0
	j.captura_arrastre = false
	j.reloj_arriba = false
	j.puede_reloj = true
	j.puede_usar = true
	j.puede_linterna = true
	j.encender(false, false)
	j.congelar(false)
	RenderingServer.global_shader_parameter_set("viento", 1.0)
	escena = e
	add_child(e)
	await e.preparar()


## Cambia de lugar dentro de una misma escena (la 3 va del bosque al puesto y vuelve).
func mudar(nombre: String) -> void:
	escena.mundo = usar_conjunto(nombre)
	escena.conjunto = nombre
	j.mundo = escena.mundo


func jugar_desde(n: int) -> void:
	jugando = true
	if piloto == null:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	for i in range(clampi(n, 1, 8), int(args.get("hasta", "8")) + 1):
		await cargar(i)
		if piloto:
			piloto.empieza(i)
		await escena.jugar()
		if piloto:
			piloto.termina(i)
	jugando = false
	if piloto:
		piloto.fin()


# ------------------------------------------------------------ capturas
const PLANOS := {1: 1, 2: 1, 3: 2, 4: 3, 5: 4, 6: 5, 7: 5, 8: 6, 9: 6, 10: 7, 11: 7, 12: 8}

## Gira la cámara de a píxeles contados y guarda cada cuadro, con y sin trama: sirve para medir si la trama vibra.
func _paneo(ruta: String) -> void:
	j.set_process(false)
	var alto := float(get_viewport().get_texture().get_size().y)
	var paso := atan(2.0 * tan(deg_to_rad(j.cam.fov) * 0.5) / alto * float(args.paneo))
	for modo in ["con", "sin"]:
		j.filtro.set_shader_parameter("tramado", 1.0 if modo == "con" else 0.0)
		for i in 5:
			j.cam.basis = Basis.from_euler(Vector3(j.pitch, j.yaw, 0)) * Basis(Vector3.UP, paso * i)
			for k in 2:
				await RenderingServer.frame_post_draw
			var im := get_viewport().get_texture().get_image()
			im.convert(Image.FORMAT_RGB8)
			im.save_png(ruta.replace(".png", "-%s%d.png" % [modo, i]))


## --pantalla=menu|opciones|pausa|final : guarda esa pantalla en --salida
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
		if cual == "opciones":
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
		if args.has("paneo"):
			await _paneo(ruta)
		print("CAPTURA ", ruta, " ", im.get_size())
	OS.kill(OS.get_process_id())      # con lavapipe la salida normal a veces se cuelga
