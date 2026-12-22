extends Escena
## La fila. Se intenta despertarla de verdad; se busca a alguien; y se sigue una fila de hongos que no da la vuelta.

var fila_: Dictionary
var linea: Contorno
var vueltas := 0
var _sube: Interactivo
var _luz: OmniLight3D


func _init() -> void:
	conjunto = "campamento"


func preparar() -> void:
	mundo.luz("noche")
	mundo.fuego(0.12)
	mundo.luz_gas.visible = false
	mundo.mesa.visible = false
	mundo.camioneta.visible = false
	mundo.aire.respira = 1.0
	mundo.aire.agua_a_otra_hora("amanecer")
	Reloj.minuto_trabado = false
	Reloj.andando = true
	Reloj.poner(2, 41)
	fila_ = durmientes(mundo.CLARO)
	luz_del_agua(0.75)
	for d in [["enorme", Vector2(3.5, 1.3), 100.0], ["barbudo", Vector2(-4.5, 2.2), -60.0]]:
		var a := actor(d[0], "mejor_lugar", d[1].x, d[1].y, deg_to_rad(d[2]), "dormida")
		inclinar(a)
		a.respirar(0.010)
	for q in [Vector2(2.4, 2.1), Vector2(-3.4, 3.2), Vector2(-0.7, 1.2)]:
		taza_servida(suelo(q.x, q.y, 0.0), q.x)


func jugar() -> void:
	await _despertarla()
	await _buscar()
	await _seguir()


# ------------------------------------------------------------ despertarla de verdad
func _despertarla() -> void:
	var c: Vector2 = mundo.CLARO
	var dee: Actor = fila_["dee"]
	var cab: Vector3 = dee.cabeza.global_position
	Sonido.escenario({"aliento": 0.60, "viento": 0.08}, 2.0)
	j.colocar(c.x + 1.1, c.y + 3.3, cab)
	j.encender(true, false)
	ui.mirilla(true)
	await ui.fundir(0.0, 2.0)
	var it := Interactivo.crear(self, cab + Vector3(0, 0.05, 0.12), Textos.ui("llamarla"), 2.5, 28.0)
	piloto_meta = it
	await it.usado
	piloto_meta = null
	it.quitar()
	j.congelar()
	j.fov = 58.0
	j.deslizar(cab.x + 0.52, cab.z + 0.98, 1.2)      # entre ella y quien duerme al lado
	j.bajar_ojos(0.90, 1.2)
	await j.mirar_a(cab, 1.2)
	await esperar(1.0)
	var quedan: Array = Textos.opciones("e11_intentos").duplicate()
	while not quedan.is_empty():
		var i: int = await ui.elegir_de(quedan)
		var que: String = quedan.pop_at(i)
		await _intento(Textos.opciones("e11_intentos").find(que), dee, cab)
	# sonríe, dormida, y se acomoda mejor la mano
	await esperar(0.8)
	Sonido.efecto("musgo", 0.45, cab)
	dee.cara("sonrisa")
	dee.girar_cabeza(5, -4)
	await esperar(2.4)
	dee.cara("dormida")
	await esperar(1.6)
	j.fov = 66.0
	await j.bajar_ojos(Jugador.OJOS, 1.0)


func _intento(cual: int, dee: Actor, cab: Vector3) -> void:
	match cual:
		0:          # la hora de verdad, con el reloj delante
			j.levantar_reloj(true)
			await j.mirar_a(j.cam.global_position + Vector3(-0.2, -0.45, -1.0), 0.8)
			await esperar(1.8)
			j.levantar_reloj(false)
			await j.mirar_a(cab, 0.7)
		1:
			await ui.fundir(1.0, 0.4)
			Sonido.efecto("agua", 0.25)
			await esperar(1.3)
			await ui.fundir(0.0, 0.3)
			await esperar(0.3)
			_salpicar(cab)
			Sonido.efecto("agua", 0.7, cab)
			dee.girar_cabeza(-3, 2)
			await esperar(0.5)
			dee.girar_cabeza(0, 0)
		2:
			Sonido.efecto("eco", 0.55, null, 0.0)
			await esperar(2.0)
	await esperar(1.8)


func _salpicar(en: Vector3) -> void:
	var p := CPUParticles3D.new()
	p.amount = 46
	p.lifetime = 0.7
	p.one_shot = true
	p.explosiveness = 0.9
	p.direction = Vector3(-0.3, 1, -0.5)
	p.spread = 55.0
	p.initial_velocity_min = 0.6
	p.initial_velocity_max = 1.9
	p.gravity = Vector3(0, -7, 0)
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.2
	var q := SphereMesh.new()
	q.radius = 0.009
	q.height = 0.026
	q.radial_segments = 5
	q.rings = 2
	p.mesh = q
	p.material_override = Materiales.crear("vidrio", {"emision_fuerza": 0.0, "tinte": Color(0.42, 0.48, 0.50), "rugosidad": 0.1})
	add_child(p)
	p.global_position = en + Vector3(0, 0.12, 0)
	p.emitting = true


# ------------------------------------------------------------ buscar a alguien
func _buscar() -> void:
	var c: Vector2 = mundo.CLARO
	j.congelar(false)
	fuente("fogata", mundo.fogata, 0.30, 14.0)
	var tel := telefono(true)
	var colgado := [false]
	colgo.connect(func(): colgado[0] = true)
	var boca := tel.global_position
	piloto_ruta.assign([suelo(c.x + 1.0, c.y + 5.6), suelo(-3.0, -13.0), suelo(-3.1, -8.0), suelo(-1.2, -2.6), suelo(1.6, -1.2), suelo(2.0, 0.6), suelo(1.9, 4.0), suelo(1.7, 8.0), suelo(-1.6, 11.8), suelo(-4.6, 14.5), suelo(boca.x + 0.1, boca.z - 1.3)])
	var t := 0.0
	while not colgado[0]:
		t += await cuadro()
		piloto_meta = tel if piloto_ruta.is_empty() and not al_telefono else null
		if t > 14.0 and t < 14.2:
			ui.avisar(Textos.ui("apurar"))
		elif t > 21.0 and t < 21.2:
			ui.avisar("")
	ui.avisar("")
	tel.quitar()
	piloto_meta = null
	# mientras tanto apareció la fila, donde estaba el sendero
	linea = contorno(0, 0)
	linea.position = Vector3.ZERO
	linea.trazar(_por_el_sendero(), 1.25, 3)
	piloto_ruta.assign([suelo(-3.4, 14.5), suelo(-1.4, 11.8), suelo(1.7, 8.0), suelo(1.9, 4.0), suelo(2.0, 0.6), suelo(1.6, -1.2), suelo(-1.2, -2.6), suelo(-3.1, -8.0), suelo(-3.0, -12.4)])
	while j.position.z > -9.6 or j.position.x < -9.0 or j.position.x > 4.0:
		await cuadro()
		if j.position.z < -16.0:       # llegó al claro por otro lado: igual da
			break
	piloto_ruta.clear()


func _por_el_sendero() -> PackedVector2Array:
	var l := Mundo.curva(PackedVector2Array([Vector2(-0.9, -2.7), Vector2(-2.6, -4.9), Vector2(-3.7, -8.6), Vector2(-3.6, -13), Vector2(-3.9, -17)]), 0.045)
	return l


# ------------------------------------------------------------ el sendero que no termina
func _seguir() -> void:
	var prendida := j.linterna.visible
	await ui.fundir(1.0, 0.9)
	for h in get_children():
		h.queue_free()
	dir.mudar("sendero")
	mundo.aire.respira = 1.1
	Reloj.poner(3, 12)
	Sonido.escenario({"aliento": 0.62, "viento": 0.10, "notas_lentas": 0.16}, 2.5)
	j.colocar(mundo.eje(14.0) + 0.15, 14.0, suelo(mundo.eje(9.0), 9.0, 0.3))
	j.encender(prendida, false)
	_luz = OmniLight3D.new()
	_luz.light_color = Color(0.50, 0.62, 0.92)
	_luz.light_energy = 0.0
	_luz.omni_range = 9.0
	_luz.omni_attenuation = 0.9
	add_child(_luz)
	mundo.piedras.visible = false
	_sube = Interactivo.crear(self, Vector3.ZERO, Textos.ui("subir_cresta"), 2.8, 40.0)
	_sube.activo = false
	var subio := [false]
	_sube.usado.connect(func(): subio[0] = true)
	await ui.fundir(0.0, 1.2)
	if not prendida:
		ui.avisar(Textos.ui("alumbrar"))
	piloto_linterna = true
	piloto_ruta.assign(_ruta_fila(14.0, 5))
	var lugar := Vector2i(roundi(j.position.x / mundo.P), roundi((j.position.z + 3.0) / mundo.P))
	var t := 0.0
	var quieto := 0.0
	while not subio[0]:
		var dt := await cuadro()
		t += dt
		if j.linterna.visible:
			ui.avisar("")
		# una vuelta: el tocón quedó atrás otra vez
		var ya := Vector2i(roundi(j.position.x / mundo.P), roundi((j.position.z + 3.0) / mundo.P))
		if ya != lugar:
			lugar = ya
			vueltas += 1
			_vuelta()
		Reloj.hora = minf(Reloj.hora + dt * 11.0, 3 * 3600.0 + 59 * 60.0 + 20.0)      # caminó una hora
		var p: Vector2 = mundo.cerca_de(mundo.PIEDRAS, j.position)
		_sube.global_position = suelo(p.x - 0.6, p.y - 0.1, 0.8)
		_luz.global_position = suelo(p.x + 0.4, p.y + 0.6, 3.4)
		_sube.activo = vueltas >= 2
		var fuerza := 0.0 if vueltas < 2 else 2.8 + 1.4 * minf(vueltas - 2, 4)
		_luz.light_energy = move_toward(_luz.light_energy, fuerza, dt * 0.9)
		quieto = quieto + dt if vueltas >= 2 else 0.0
		if vueltas >= 2 and piloto_ruta.is_empty():
			piloto_meta = _sube
	piloto_meta = null
	piloto_linterna = false
	j.congelar()
	Sonido.efecto("paso_roca_1", 0.5)
	await ui.fundir(1.0, 1.4)
	Sonido.efecto("paso_roca_2", 0.4)


## Cada vuelta hay una taza más. Nadie la sirvió. El soplo se oye más cerca.
func _vuelta() -> void:
	mundo.poner_tazas(mini(vueltas, 6))
	mundo.piedras.visible = vueltas >= 2
	mundo.aire.respira = 1.1 + 0.25 * minf(vueltas, 5)
	Sonido.ambiente("aliento", minf(0.62 + 0.09 * vueltas, 1.0), 3.0)
	Sonido.ambiente("notas_lentas", minf(0.16 + 0.06 * vueltas, 0.45), 3.0)
	if vueltas == 1 and dir.piloto:
		pass


func _ruta_fila(desde: float, cada: int) -> Array[Vector3]:
	var r: Array[Vector3] = []
	var fin: float = -2.0 * mundo.P + mundo.PIEDRAS.y + 1.0
	var z := desde - cada
	while z > fin:
		r.append(suelo(mundo.eje(z) + 0.1, z))
		z -= cada
	r.append(suelo(mundo.eje(fin) + 0.4, fin))
	return r


func plano(_n: int) -> void:
	for h in get_children():
		h.queue_free()
	dir.mudar("sendero")
	mundo.poner_tazas(3)
	j.colocar(mundo.eje(1.5) + 0.35, 1.5, suelo(0.9, -4.0, 0.2))
	j.encender(true, false)
