extends Escena
## Cinco minutos más. Negro, sonido y una opción; después, el clip.

const TAZAS := Vector2(-0.10, 1.04)
var dee: Actor
var cont: Contorno
var tazas: Array[Node3D] = []
const DORMIDA := Vector2(-0.10, -0.45)      ## respecto al centro del claro
const GIRO := deg_to_rad(5.0)             ## la cara queda hacia quien llega


func _init() -> void:
	conjunto = "campamento"


func preparar() -> void:
	mundo.aire.respira = 0.45      # apenas: los árboles se mecen todos a la vez
	mundo.luz("noche")
	mundo.fuego(0.0)
	mundo.luz_gas.visible = false
	Reloj.poner(3, 47)
	_armar()


func _armar() -> void:
	var c: Vector2 = mundo.CLARO
	# Dee, adentro del contorno, dormida. Los hongos ya brotaron.
	dee = tapado("dee", c.x + DORMIDA.x, c.y + DORMIDA.y, GIRO)
	cont = contorno(c.x + DORMIDA.x, c.y + DORMIDA.y, GIRO)
	cont.holgura = 0.05
	cont.mostrar("mejor_lugar", 1.0, 11)
	# dos tazas servidas y los hongos limpios, en una tabla
	var tabla := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(0.96, 0.025, 0.30)
	tabla.mesh = b
	tabla.material_override = Materiales.crear("madera", {"tinte": Color("#7a5c3a")})
	poner(tabla, TAZAS.x, TAZAS.y, deg_to_rad(-27), 0.03)
	for i in 2:
		var t := Materiales.pieza("cocina", "taza_clara")
		tabla.add_child(t)
		t.position = Vector3(0.30 + i * 0.115, 0.0125, 0.045 - i * 0.085)
		t.rotation.y = 0.9 + i * 2.2
		t.add_child(Materiales.pieza("cocina", "cafe"))
		tazas.append(t)
		vapor(t.global_position + Vector3(0, 0.10, 0), 0.045, 0.42, Color(0.66, 0.60, 0.50, 0.13), 40)
	# por tamaño, con el sombrero hacia el mismo lado
	var x := -0.435
	for i in 7:
		var h := MeshInstance3D.new()
		h.mesh = Contorno.mallas()[0]
		h.material_override = Contorno.material_hongo()
		tabla.add_child(h)
		var s := 0.62 + 0.13 * i
		h.scale = Vector3.ONE * s
		h.rotation = Vector3(0, 0.12, PI / 2 - 0.30)       # acostados, sombrero a la izquierda
		h.position = Vector3(x + 0.050 * s, 0.0125 + 0.020 * s, 0.05)
		x += 0.076 * s + 0.012
	var caf := Materiales.pieza("cocina", "cafetera")
	poner(caf, 0.62, 1.30, 0.6)
	var nav := Materiales.pieza("cocina", "navaja")
	tabla.add_child(nav)
	nav.position = Vector3(-0.12, 0.022, -0.09)
	nav.rotation = Vector3(0, PI / 2 + 0.1, PI / 2)


func jugar() -> void:
	ui.mirilla(false)
	j.congelar()
	j.puede_reloj = false
	j.puede_linterna = false
	j.puede_camara = false
	Sonido.escenario({"fogata": 0.12, "viento": 0.10}, 1.5)
	await esperar(2.2)
	# 1. la cafetera, el raspado, cuatro notas que no terminan
	Sonido.efecto("cafetera", 0.6, null, 0.0)
	await esperar(2.0)
	_raspar(0.55)
	await esperar(2.0)
	Sonido.efecto("tarareo", 0.45, null, 0.0)
	await esperar(3.2)
	await _solo("e7_cinco")
	# 2. sigue raspando, más bajito, como quien hace caso
	_volumen = 0.24
	await esperar(3.4)
	Sonido.efecto("servir", 0.45, null, 0.0)
	await esperar(3.0)
	await _solo("e7_cinco")
	_raspando = false
	await _te_tapan()
	# 3. una segunda taza. El tarareo otra vez, más grave. Silencio.
	Sonido.efecto("servir", 0.40, null, 0.04)
	await esperar(2.6)
	Sonido.efecto("tarareo_grave", 0.50, null, 0.0)
	await esperar(3.4)
	Sonido.callar_ambientes(1.2)
	await esperar(2.2)
	while true:
		var i: int = await ui.elegir("e7_levantarse")
		if i == 0:
			break
		await esperar(0.35)      # ya no hace nada
	await _levantarse()
	await _buscar()


## Entre sueños: alguien respira muy cerca, y no es Dee. Los ojos se abren apenas.
func _te_tapan() -> void:
	await esperar(1.4)
	for i in 3:
		Sonido.efecto("descalzo_%d" % (i + 1), 0.22 + 0.09 * i, null, 0.03)
		await esperar(0.85)
	Sonido.ambiente("respira_quien", 0.55, 0.8)
	await esperar(1.6)
	mundo.fuego(0.42)
	j.puede_camara = false
	j.colocar(1.30, -1.05, suelo(0.0, 0.42, 0.34), 0.30)
	j.parpado(1.0)
	ui.velo.color.a = 0.0
	j.parpadear(0.42, 1.1)
	await esperar(0.5)
	await subir_cobija(3.0)
	Sonido.efecto("golpe_sordo", 0.10, null, 0.0)      # dos palmaditas
	await esperar(0.34)
	Sonido.efecto("golpe_sordo", 0.08, null, 0.0)
	await esperar(0.5)
	await j.parpadear(1.0, 0.7)
	ui.velo.color.a = 1.0
	quitar_cobija()
	mundo.fuego(0.0)
	await esperar(0.8)
	Sonido.ambiente("respira_quien", 0.0, 2.5)
	await esperar(1.8)


var _raspando := false
var _volumen := 0.5
func _raspar(v: float) -> void:
	_raspando = true
	_volumen = v
	while _raspando and is_inside_tree():
		Sonido.efecto("raspado_%d" % randi_range(1, 3), _volumen, null, 0.05)
		await esperar(randf_range(0.55, 0.95))


func _solo(clave: String) -> void:
	await ui.elegir(clave)
	await esperar(0.4)


func _levantarse() -> void:
	Sonido.escenario({"viento": 0.42, "grillos": 0.12, "fogata": 0.16}, 2.0)
	j.colocar(0.95, -0.62, suelo(TAZAS.x, TAZAS.y, 0.05), 0.35)
	j.parpado(1.0)
	ui.velo.color.a = 0.0
	Sonido.efecto("tela", 0.4)
	await j.parpadear(0.0, 1.8)
	await j.bajar_ojos(0.85, 1.0)
	await esperar(1.6)
	await j.bajar_ojos(Jugador.OJOS, 1.0)
	j.congelar(false)
	j.puede_linterna = true
	j.puede_reloj = true
	j.puede_camara = true
	ui.mirilla(true)
	ui.avisar(Textos.ui("alumbrar"))


func _buscar() -> void:
	var c: Vector2 = mundo.CLARO
	piloto_linterna = true
	piloto_ruta = [suelo(-0.9, -2.6), suelo(-3.1, -8.0), suelo(-3.0, -13.0), suelo(c.x + 0.6, c.y + 4.2), suelo(c.x + 0.7, c.y + 1.9)]
	var it := Interactivo.crear(self, dee.cabeza.global_position + Vector3(0, 0.05, 0.25), "[%s]" % Textos.opciones("e7_despertarla")[0], 2.7, 26.0)
	var usado := [false]
	it.usado.connect(func(): usado[0] = true)
	var cortado := false
	var t := 0.0
	seguir_pasos(0.34)
	while not usado[0]:
		t += await cuadro()
		if t > 5.0 and t < 5.3 or j.linterna.visible:
			ui.avisar("")
		elif not j.linterna.visible and j.objetivo == null:
			ui.avisar(Textos.ui("alumbrar"))
		piloto_meta = it if piloto_ruta.is_empty() else null
		var d := Vector2(j.position.x, j.position.z).distance_to(c)
		# lo único que cambia: se corta el viento
		j.fov = 46.0 if d < 3.6 and j.linterna.visible else 66.0
		if not cortado and d < 5.4:
			cortado = true
			_siguen = false
			Sonido.callar_ambientes(0.6)
			create_tween().tween_method(func(v: float): RenderingServer.global_shader_parameter_set("viento", v), 1.0, 0.0, 0.6)
		elif cortado and d > 9.0:
			cortado = false
			Sonido.escenario({"viento": 0.35, "fogata": 0.12}, 1.5)
			RenderingServer.global_shader_parameter_set("viento", 1.0)
	piloto_meta = null
	ui.avisar("")
	it.quitar()
	await _despertarla()


func _despertarla() -> void:
	_siguen = false
	j.puede_camara = false
	j.subir_camara(false)
	j.congelar()
	j.puede_linterna = false
	var cab := dee.cabeza.global_position
	# del lado de la cara, el mismo lugar desde donde se mira el reloj en la escena 8
	j.fov = 60.0
	j.deslizar(cab.x + 0.85, cab.z + 0.62, 1.8)
	j.bajar_ojos(0.88, 1.8)
	await j.mirar_a(cab + Vector3(-0.02, -0.04, 0.10), 1.8)
	await esperar(1.0)
	dee.cara("neutra")
	await esperar(1.0)
	dee.girar_cabeza(-10, 14)
	await ui.decir("e7_quehora")
	await esperar(1.6)
	await ui.elegir("e7_todavia")
	await esperar(0.6)
	dee.cara("sonrisa")
	await ui.decir("e7_quebueno")
	await esperar(0.7)
	await ui.decir("e7_sone", 4.0)
	await esperar(0.6)
	dee.girar_cabeza(0, 0)
	dee.cara("dormida")
	await esperar(2.4)


func plano(n: int) -> void:
	var c: Vector2 = mundo.CLARO
	if dir.args.has("tapan"):
		mundo.fuego(0.42)
		j.colocar(1.30, -1.05, suelo(0.0, 0.42, 0.34), 0.30)
		j.parpado(0.42)
		j.set_process(false)
		subir_cobija(3.0)
		await esperar(float(dir.args.tapan))
	elif n == 10:
		mundo.fuego(0.0)
		j.colocar(0.98, -0.02, suelo(TAZAS.x + 0.22, TAZAS.y - 0.26, 0.10), 0.66)
		j.fov = 42.0
		j.cam.fov = 42.0
	else:
		mundo.fuego(0.0)
		RenderingServer.global_shader_parameter_set("viento", 0.0)
		j.colocar(c.x + 0.36, c.y + 0.74, suelo(c.x - 0.03, c.y - 0.31, 0.04))
		j.fov = 58.0
		j.cam.fov = 58.0
		j.encender(true, false)


func _exit_tree() -> void:
	j.fov = 66.0
