extends Escena
## Todavía son las cuatro. La guardia, la hora exacta y los hongos brotando a la vista.

const CAMA := Vector2(-0.35, -1.95)
const GIRO := -PI / 2                 ## cabeza hacia +x, cerca de quien cuida
const ASIENTO := Vector2(1.72, -0.55)
var dee: Actor
var ladron: Actor
var cont: Contorno
var fuerza := 1.0
var corriendo := false


func _init() -> void:
	conjunto = "campamento"


func preparar() -> void:
	mundo.luz("noche")
	mundo.fuego(1.0)
	mundo.luz_gas.visible = false
	Reloj.poner(23, 10)
	dee = actor("dee", "tabla", CAMA.x, CAMA.y, GIRO, "dormida")
	dee.position.y += 0.02
	dee.respirar(0.007)
	var al := Materiales.pieza("cocina", "almohada")
	poner(al, CAMA.x + 0.78, CAMA.y, PI / 2, -0.05)
	al.scale = Vector3(0.85, 0.7, 0.85)
	_manta()
	contorno(5.6, -6.6, deg_to_rad(120)).mostrar("jugador_boca_arriba", 1.0, 21)


func _manta() -> void:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(1.95, 0.022, 0.72)
	m.mesh = b
	m.material_override = Materiales.crear("lona", {"tinte": Color("#6d5038"), "patron": Materiales.tex("cuadros"), "patron_tam": 0.4, "patron_fuerza": 0.5})
	poner(m, CAMA.x + 0.02, CAMA.y, 0.0, 0.006)


func jugar() -> void:
	Sonido.escenario({"grillos": 0.32, "fogata": 0.5, "viento": 0.22}, 1.5)
	j.colocar(ASIENTO.x + 0.5, ASIENTO.y + 1.1, suelo(CAMA.x + 0.3, CAMA.y, 0.3))
	ui.mirilla(true)
	await ui.fundir(0.0, 1.8)
	await esperar_uso(suelo(ASIENTO.x, ASIENTO.y, 0.35), Textos.ui("sentarse"), 2.2, 50.0)
	await _sentarse()
	ui.avisar(Textos.ui("reloj"))
	Reloj.velocidad = 0.0
	corriendo = true
	# el tiempo corre acelerado hasta las 3:58
	var falta := fposmod(3.0 * 3600 + 58.0 * 60 - Reloj.hora, 86400.0)
	Reloj.velocidad = falta / 24.0
	if dir.piloto:
		j.levantar_reloj(true)
	var lena := Interactivo.crear(self, suelo(1.5, 1.2, 0.2), Textos.ui("lena"), 2.6, 26.0)
	lena.usado.connect(_echar_lena.bind(lena))
	mundo.fuego(0.42, false)
	while Reloj.hora > 12.0 * 3600 or Reloj.hora < 3 * 3600 + 58 * 60 - Reloj.velocidad * 0.05:
		await cuadro()
		piloto_meta = lena if is_instance_valid(lena) and lena.activo and not ui.hablando else null
	# y ahí vuelve al ritmo real
	Reloj.velocidad = 1.0
	Reloj.poner(3, 58, 0.0)
	ui.avisar("")
	await _guardia(lena)
	if is_instance_valid(lena):
		lena.quitar()
	await _las_cuatro()
	await _amanece()


func _sentarse() -> void:
	j.congelar()
	j.deslizar(ASIENTO.x, ASIENTO.y, 0.8)
	j.bajar_ojos(0.98, 0.8)
	Sonido.efecto("tela", 0.4)
	await j.mirar_a(suelo(CAMA.x + 0.55, CAMA.y, 0.25), 0.9)
	j.congelar(false)
	j.puede_caminar = false


func _echar_lena(it: Interactivo) -> void:
	it.activo = false
	Sonido.efecto("madera", 0.6)
	await esperar(0.5)
	Sonido.efecto("chispas", 0.6, suelo(0, 0, 0.4))
	mundo.fuego(1.0, false)
	await esperar(16.0)
	mundo.fuego(0.5, false)
	if is_instance_valid(it):
		it.activo = true


## De 3:58 a 4:00, dos minutos de verdad. A los pocos segundos llega el ladrón.
func _guardia(lena: Interactivo) -> void:
	var robado := false
	while Reloj.hora < 4 * 3600:
		await cuadro()
		piloto_meta = lena if is_instance_valid(lena) and lena.activo and lena.usos < 3 else null
		if not robado and Reloj.hora > 3 * 3600 + 58 * 60 + 14:
			robado = true
			_ladron()
	Sonido.efecto("tic", 0.35)


func _ladron() -> void:
	ladron = actor("muchacho", "roba", 5.0, -5.6, deg_to_rad(-30), "seria")
	ladron.colgar("agarre_d", Materiales.pieza("cocina", "navaja"))
	var t := 0.0
	var visto := false
	while not visto and t < 85.0:
		var dt := await cuadro()
		t += dt
		if fmod(t, 1.4) < dt:
			Sonido.efecto("corte", 0.5, ladron.global_position)
		if dir.piloto:
			piloto_linterna = true
			piloto_mira = ladron.global_position + Vector3(0, 0.6, 0)
		if j.linterna.visible:
			var d := (ladron.global_position + Vector3(0, 0.6, 0) - j.cam.global_position).normalized()
			visto = rad_to_deg((-j.cam.global_basis.z).angle_to(d)) < 13.0
	if not visto:
		ladron.queue_free()
		return
	# se queda quieto, avergonzado, y se va en puntas de pie
	ladron.soltar("agarre_d")
	var d2 := j.global_position - ladron.global_position
	ladron.poner_pose("parado")
	ladron.colgar("almohada", Materiales.pieza("cocina", "almohada"), Transform3D(Basis.from_scale(Vector3(0.80, 0.95, 0.85)), Vector3.ZERO))
	ladron.rotation.y = atan2(-d2.x, -d2.z)
	ladron.cara("susto")
	Sonido.efecto("tos_1", 0.3, ladron.global_position)
	await esperar(1.7)
	ladron.girar_cabeza(0, -24)
	await esperar(0.9)
	ladron.girar_cabeza(0, 0)
	ladron.soltar("almohada")
	piloto_mira = null
	piloto_linterna = false
	ladron.pasear([suelo(8.6, -10.5), suelo(12.0, -18.0), suelo(16.0, -26.0)] as Array[Vector3], ["huye"], 2.3)
	for i in 16:
		Sonido.efecto("paso_%d" % randi_range(1, 3), 0.35, ladron.global_position)
		ladron.scale.x = -ladron.scale.x if false else 1.0
		await esperar(0.21)
	ladron.queue_free()


func _las_cuatro() -> void:
	j.puede_linterna = false
	var cabeza := dee.cabeza.global_position
	await esperar_uso(cabeza, Textos.ui("tocar_hombro"), 3.0, 30.0)
	Reloj.andando = false
	j.levantar_reloj(false)
	j.encender(false)
	j.congelar()
	j.puede_reloj = false
	j.deslizar(1.12, -1.18, 0.9)
	j.bajar_ojos(0.62, 0.9)
	await j.mirar_a(cabeza + Vector3(-0.04, 0.02, 0), 0.9)
	Sonido.efecto("tela", 0.35)
	await esperar(0.5)
	# abre los ojos con la cara de los once años
	dee.cara("susto")
	Sonido.efecto("respiro", 0.5, cabeza)
	dee.girar_cabeza(-34, 0)
	await esperar(0.7)
	await ui.decir("e5_quehora")
	await ui.elegir("e5_cuatro")
	await esperar(0.3)
	await ui.decir("e5_tengo")
	await ui.elegir("e5_no")
	await esperar(0.5)
	dee.cara("neutra")           # se le afloja la frente
	await esperar(0.9)
	dee.cara("sonrisa")          # después la boca
	await esperar(0.5)
	await ui.decir("e5_quebueno")
	await esperar(0.8)
	await ui.decir("e5_panaderia")
	dee.cara("neutra")
	dee.girar_cabeza(-8, 0)
	await ui.decir("e5_peor")
	await esperar(0.5)
	dee.girar_cabeza(0, 0)
	dee.cara("dormida")
	Sonido.efecto("exhala", 0.4, cabeza)
	Reloj.andando = true
	await esperar(2.4)
	await ui.fundir(1.0, 1.6)


func _preparar_amanecer() -> void:
	mundo.luz("amanecer")
	mundo.fuego(0.12)
	Reloj.poner(6, 24)
	j.congelar()
	j.colocar(1.75, -0.45, suelo(CAMA.x + 0.25, CAMA.y, 0.25))


func _amanece() -> void:
	_preparar_amanecer()
	Sonido.escenario({"pajaros": 0.35, "viento": 0.28, "fogata": 0.10}, 1.5)
	j.parpado(0.0)
	await ui.fundir(0.0, 1.8)
	await esperar(1.4)
	# se levanta: y mientras se levanta, brotan
	dee.cara("neutra")
	await esperar(0.8)
	await _se_incorpora()
	await esperar(1.6)
	dee.girar_cabeza(-30, -6)
	await esperar(0.5)
	dee.cara("sonrisa")
	await ui.decir("e5_tabla")
	await esperar(1.6)
	await ui.fundir(1.0, 1.4)


func _se_incorpora() -> void:
	cont = contorno(CAMA.x, CAMA.y, GIRO)
	dee.poner_pose("media")
	Sonido.efecto("tela", 0.4)
	cont.brotar("dee_tabla", 1.0, 4.6, 31)
	await esperar(2.0)
	dee.poner_pose("sentada")
	Sonido.efecto("tela", 0.4)
	if cont.brotando:
		await cont.broto


func plano(n: int) -> void:
	if n == 6:
		Reloj.poner(3, 59, 20)
		mundo.fuego(1.0)
		j.colocar(1.02, -0.72, dee.cabeza.global_position + Vector3(-0.42, 0.02, 0), 0.60)
	else:
		_preparar_amanecer()
		j.colocar(1.75, -0.45, suelo(CAMA.x + 0.10, CAMA.y, 0.30))
		dee.poner_pose("media")
		dee.cara("neutra")
		cont = contorno(CAMA.x, CAMA.y, GIRO)
		cont.brotar("dee_tabla", 1.0, 4.6, 31)
		cont._process(2.9)
		cont.set_process(false)
		cont.brotando = false


func _exit_tree() -> void:
	Reloj.velocidad = 1.0
	Reloj.andando = true
