extends Escena
## Todavía son las cuatro. La guardia, la hora exacta y los hongos brotando a la vista.

const CAMA := Vector2(-0.10, -1.95)
const GIRO := deg_to_rad(-52.0)       ## acostada de través: quien cuida la ve de costado
const ASIENTO := Vector2(1.72, -0.55)
const RODILLAS := Vector2(-0.36, -2.62)      ## donde se arrodilla el otro, del lado oscuro
const GIRO_R := deg_to_rad(218.0)
var dee: Actor
var ladron: Actor
var otro: Quien
var doblada: Node3D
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
	dee.sin_gorro()
	dee.respirar(0.007)
	doblada = cobija_doblada(CAMA.x - 1.02, CAMA.y + 0.78, GIRO + 0.12)
	var al := Materiales.pieza("cocina", "almohada")
	poner(al, CAMA.x + 0.79 * sin(-GIRO), CAMA.y - 0.79 * cos(GIRO), GIRO, -0.055)
	al.scale = Vector3(0.85, 0.7, 0.85)
	contorno(5.6, -6.6, deg_to_rad(120)).mostrar("jugador_boca_arriba", 1.0, 21)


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
	if dir.piloto:
		j.levantar_reloj(false)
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
	await j.mirar_a(suelo(CAMA.x + 0.35, CAMA.y - 0.3, 0.25), 0.9)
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


## De 3:58 a 4:00, dos minutos de verdad. A los pocos segundos llega el ladrón; después, el otro.
func _guardia(lena: Interactivo) -> void:
	_ladron()
	var ya := false
	while Reloj.hora < 4 * 3600 or otro != null:
		await cuadro()
		piloto_meta = lena if is_instance_valid(lena) and lena.activo and lena.usos < 2 and not ya else null
		if not ya and Reloj.hora > 3 * 3600 + 58 * 60 + 46 and ladron == null:
			ya = true
			lena.activo = false
			await _el_otro()
	Sonido.efecto("tic", 0.35)


func _ladron() -> void:
	await esperar(6.0)
	ladron = actor("muchacho", "roba", 5.0, -5.6, deg_to_rad(-30), "seria")
	ladron.colgar("agarre_d", Materiales.pieza("cocina", "navaja"))
	var t := 0.0
	var visto := false
	while not visto and t < 32.0:
		var dt := await cuadro()
		t += dt
		if fmod(t, 1.4) < dt:
			Sonido.efecto("corte", 0.5, ladron.global_position)
		if dir.piloto:
			piloto_linterna = true
			piloto_mira = ladron.global_position + Vector3(0, 0.6, 0)
		if j.linterna.visible or j.nocturna and j.camara_arriba:
			visto = lejos_de_la_vista(ladron.global_position + Vector3(0, 0.6, 0)) < 13.0
	if visto:        # se queda quieto, muerto de vergüenza
		ladron.soltar("agarre_d")
		var d2 := j.global_position - ladron.global_position
		ladron.poner_pose("parado")
		ladron.rotation.y = atan2(-d2.x, -d2.z)
		ladron.cara("susto")
		Sonido.efecto("tos_1", 0.3, ladron.global_position)
		await esperar(1.1)
		await ui.decir("e5_yocorto")
		ladron.girar_cabeza(-52, 0)      # mira hacia atrás, a lo oscuro
		await esperar(0.9)
	piloto_mira = null
	piloto_linterna = false
	ladron.pasear([suelo(8.6, -10.5), suelo(12.0, -18.0), suelo(16.0, -26.0)] as Array[Vector3], ["huye"], 2.7)
	for i in 15:
		Sonido.efecto("paso_%d" % randi_range(1, 3), 0.35, ladron.global_position)
		await esperar(0.20)
	Sonido.efecto("rama_1", 0.4, ladron.global_position)
	ladron.queue_free()
	ladron = null


## Solo se ve por la cámara. A simple vista, la cobija sube sola.
func _el_otro() -> void:
	otro = quien_en(-7.0, -8.4)
	otro.callar()
	otro.oido = 0.0
	otro.andar = 0.80
	otro.visible = false
	mundo.fuego(0.05, false)
	Sonido.escenario({"fogata": 0.05, "viento": 0.06}, 2.6)
	await esperar(1.6)
	for k in 3:
		j.linterna.light_energy = 0.0
		if j.linterna.visible:
			Sonido.efecto("clic", 0.2, null, 0.0)
			j.encender(false, false)
			await esperar(0.10)
			j.encender(k < 2, false)
			await esperar(0.13)
	j.puede_linterna = false
	await esperar(1.0)
	Sonido.efecto("cierre_carpa", 0.75, suelo(-6.4, -5.0, 0.8))
	await esperar(1.6)
	otro.rondar([suelo(-3.3, -5.6), suelo(-0.9, -3.5), suelo(RODILLAS.x, RODILLAS.y)] as Array[Vector3], {2: 90.0})
	var visto := 0.0
	var arrodillado := 0.0
	var t := 0.0
	var tarareo := 3.5
	while visto < 2.8 and Reloj.hora < 3 * 3600 + 59 * 60 + 48:
		var dt := await cuadro()
		t += dt
		tarareo -= dt
		if tarareo < 0.0:
			tarareo = 8.5
			otro.tararear(0.75)
		otro.visible = j._noc_t > 0.5
		if j.camara_arriba and j.nocturna:
			ui.avisar("")
		else:
			ui.avisar(Textos.ui("visor") if j.camara_arriba else Textos.ui("subir_camara"))
		if dir.piloto:
			piloto_camara = true
			piloto_mira = otro.global_position + Vector3(0, 0.9, 0)
		if otro.estado == Quien.TAPA:
			otro.rotation.y = GIRO_R
			arrodillado += dt
			if arrodillado > 1.8 and dee.pose != "tabla_tapada":
				_tapar_a_dee()
			if otro.visible and arrodillado > 1.8 and lejos_de_la_vista(otro.global_position + Vector3(0, 0.8, 0)) < 17.0:
				visto += dt
	ui.avisar("")
	if dee.pose != "tabla_tapada":
		_tapar_a_dee()
	if visto >= 2.8:
		# voltea la cabeza hacia la cámara, con los ojos cerrados
		otro._voz.stop()
		otro.voltear_hacia(j.cam.global_position)
		Sonido.efecto("tension", 0.35, null, 0.0)
		await esperar(1.5)
		j.falla = 1.0
		susto("golpe", 1.0)
		await esperar(0.10)
	otro.queue_free()
	otro = null
	piloto_camara = false
	piloto_mira = null
	j.falla = maxf(j.falla, 0.8)
	Sonido.efecto("visor_prende", 0.4, null, 0.0)
	await esperar(1.6)
	Sonido.escenario({"grillos": 0.22, "fogata": 0.22, "viento": 0.20}, 6.0)
	mundo.fuego(0.36, false)


func _tapar_a_dee() -> void:
	Sonido.efecto("cobija_2", 0.6, dee.global_position + Vector3(0, 0.3, 0))
	doblada.visible = false
	dee.poner_pose("tabla_tapada")
	dee.respirar(0.010)


func _las_cuatro() -> void:
	j.puede_linterna = false
	j.puede_camara = false
	j.subir_camara(false)
	var cabeza := dee.cabeza.global_position
	await esperar_uso(cabeza, Textos.ui("tocar_hombro"), 3.0, 30.0)
	Reloj.andando = false
	j.levantar_reloj(false)
	j.encender(false)
	j.congelar()
	j.puede_reloj = false
	mundo.fuego(0.95, false)          # alguien tiene que verle la cara
	j.fov = 40.0
	j.deslizar(cabeza.x + 0.42, cabeza.z + 0.86, 1.1)
	j.bajar_ojos(0.74, 1.1)
	await j.mirar_a(cabeza + Vector3(-0.10, 0.02, 0.04), 1.1)
	Sonido.efecto("tela", 0.35)
	await esperar(0.5)
	# abre los ojos con la cara de los once años
	dee.cara("susto")
	Sonido.efecto("respiro", 0.5, cabeza)
	dee.girar_cabeza(38, 0)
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
	dee.girar_cabeza(10, 0)
	await ui.decir("e5_peor")
	await esperar(0.5)
	dee.girar_cabeza(0, 0)
	dee.cara("dormida")
	Sonido.efecto("exhala", 0.4, cabeza)
	Reloj.andando = true
	j.fov = 60.0
	await esperar(2.4)
	await ui.fundir(1.0, 1.6)


func _preparar_amanecer() -> void:
	mundo.luz("amanecer")
	mundo.fuego(0.12)
	Reloj.poner(6, 24)
	_tapar_a_dee()
	j.puede_camara = false
	j.congelar()
	j.colocar(1.75, -0.45, suelo(CAMA.x + 0.10, CAMA.y - 0.1, 0.25))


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
	dee.girar_cabeza(34, -6)
	await esperar(0.5)
	dee.cara("sonrisa")
	await ui.decir("e5_tabla")
	await esperar(0.9)
	# al lado de la suya hay otra cosa: dos rodillas y una mano
	dee.girar_cabeza(-58, -14)
	j.fov = 46.0
	await j.mirar_a(suelo(RODILLAS.x + 0.10, RODILLAS.y + 0.10), 1.5)
	await esperar(0.9)
	await ui.decir("e5_tuyo")
	await ui.elegir("e5_tuyo")
	await esperar(0.9)
	await ui.decir("e5_ah")
	await esperar(1.8)
	await ui.fundir(1.0, 1.4)


func _se_incorpora() -> void:
	cont = contorno(CAMA.x, CAMA.y, GIRO)
	dee.poner_pose("media")
	_en_las_piernas("media")
	Sonido.efecto("cobija_3", 0.4)
	cont.brotar("dee_tabla", 1.0, 4.6, 31)
	await esperar(2.0)
	dee.poner_pose("sentada")
	_en_las_piernas("sentada")
	Sonido.efecto("tela", 0.4)
	_rodillas()
	if cont.brotando:
		await cont.broto


func _en_las_piernas(que: String) -> void:
	dee.cuerpos[que].add_child(Materiales.modelo("cobija_" + que))


## Lo que dejó el que se arrodilló. Brotó anoche, cuando se levantó.
func _rodillas() -> void:
	contorno(RODILLAS.x, RODILLAS.y, GIRO_R).mostrar("rodillas", 1.0, 5)


func plano(n: int) -> void:
	if n == 6:
		Reloj.poner(3, 59, 20)
		mundo.fuego(0.05)
		_tapar_a_dee()
		otro = quien_en(RODILLAS.x, RODILLAS.y, "rodillas")
		otro.callar()
		otro.rotation.y = GIRO_R
		j.colocar(ASIENTO.x, ASIENTO.y, suelo(RODILLAS.x + 0.25, RODILLAS.y + 0.15, 0.62), 0.98)
		if dir.args.has("gira"):
			otro._hombro = float(dir.args.gira)
			otro.voltear_hacia(j.position + Vector3(0, 0.98, 0))
			otro._girar_la_cabeza(9.0)
		if not dir.args.has("sin"):
			j.camara_arriba = true
			j.nocturna = true
			j._cam_t = 1.0
		j.fov = 60.0
	else:
		_preparar_amanecer()
		j.colocar(1.55, -0.55, suelo(CAMA.x + 0.06, CAMA.y - 0.12, 0.16))
		j.fov = 44.0
		j.cam.fov = 44.0
		dee.poner_pose("media")
		_en_las_piernas("media")
		dee.cara("neutra")
		cont = contorno(CAMA.x, CAMA.y, GIRO)
		cont.brotar("dee_tabla", 1.0, 4.6, 31)
		cont._process(2.9)
		cont.set_process(false)
		cont.brotando = false


func _exit_tree() -> void:
	j.fov = 66.0
	Reloj.velocidad = 1.0
	Reloj.andando = true
