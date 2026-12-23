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
	for i in 6:
		Sonido.paso("paso_roca", 0.32)
		await esperar(0.29)
	await _correr()


# ------------------------------------------------------------ hacia abajo
const LARGO := 138.0
var grupo: Array[Quien] = []
var _z0 := 14.0
var _agarrado := false
var _corren := false
var _mirados := 0.0
var _salto := 0.0

## Arriba ya es de día. Entre los árboles, abajo, no. Detrás bajan muchos pies descalzos.
## Quietos mientras se los mira; pero mirarlos cuesta: la linterna parpadea y están más cerca.
func _correr() -> void:
	dir.mudar("sendero")
	mundo.poner_tazas(0)
	mundo.piedras.visible = false
	Reloj.minuto_trabado = true
	Reloj.poner(4, 0, 20.0)
	RenderingServer.global_shader_parameter_set("viento", 1.0)
	Sonido.callar_ambientes(0.6)
	Sonido.ambiente("aliento", 0.5, 2.0)
	j.colocar(mundo.eje(_z0), _z0, suelo(mundo.eje(_z0 - 8.0), _z0 - 8.0, 1.4))
	j.congelar(false)
	j.encender(true, false)
	j.velocidad = 2.35
	ui.mirilla(true)
	ui.avisar(Textos.ui("apurar"))
	await ui.fundir(0.0, 0.9)
	piloto_corre = true
	_por_donde()
	var delante := _los_de_delante()
	seguir_pasos(0.45)
	while _bajado() < 15.0:
		await cuadro()
	ui.avisar("")
	_siguen = false
	_salir_detras(9.0)
	while _bajado() < LARGO:
		var dt := await cuadro()
		_perseguir(dt)
		delante = delante.filter(is_instance_valid)
		for q: Quien in delante:       # los que esperan a la orilla voltean al que pasa
			if q:
				var d := q.distancia()
				if d < 5.0:
					q.voltear_hacia(j.cam.global_position)
				if d > 9.0 and q.global_position.z > j.position.z:
					q.queue_free()
		var t := smoothstep(LARGO - 34.0, LARGO - 4.0, _bajado())
		mundo.mezclar_luz("noche", "dia_enorme", t)
		if t > 0.15 and _corren:
			_dejar_de_correr()
		if _agarrado:
			_agarrado = false
			await _de_nuevo()
	piloto_corre = false
	piloto_ruta.clear()
	j.congelar()
	ui.mirilla(false)
	await ui.fundir(1.0, 0.7)


func _bajado() -> float:
	return _z0 - j.position.z


func _por_donde() -> void:
	piloto_ruta.clear()
	var z := j.position.z - 2.0
	while z > _z0 - LARGO - 3.0:
		piloto_ruta.append(suelo(mundo.eje(z), z))
		z -= 2.0


func _los_de_delante() -> Array:
	var l := []
	for d in [[34.0, 1.35], [58.0, -1.45], [61.0, 1.5], [84.0, -1.3], [86.5, 1.25], [89.0, -1.35]]:
		var z: float = _z0 - d[0]
		var q := quien_en(mundo.eje(z) + d[1], z)
		q.callar()
		q._aire.stop()
		q._hombro = 0.55
		q.rotation.y = PI * 0.5 * signf(-d[1]) + PI + 0.3 * sin(z)      # de espaldas al sendero
		q.otro(l.size() + 2)
		l.append(q)
	tender_cama(mundo.eje(_z0 - 47.0) + 0.7, _z0 - 47.0, deg_to_rad(8.0))
	tender_cama(mundo.eje(_z0 - 73.0) - 0.6, _z0 - 73.0, deg_to_rad(-12.0))
	return l


func _salir_detras(dist: float) -> void:
	for q in grupo:
		q.queue_free()
	grupo.clear()
	for i in 7:
		var q := quien_en(0, 0)
		q.callar()
		if i > 1:
			q._aire.stop()
		q.set_meta("lado", [0.25, -1.0, 1.5, -2.3, 2.9, 0.8, -0.5][i])
		q.set_meta("atras", [0.0, 1.3, 0.7, 2.6, 2.0, 3.6, 5.2][i])
		q.otro(i)
		q.set_meta("a", dist)
		grupo.append(q)
	_corren = true
	_mirados = 0.0
	_acomodar()
	Sonido.ambiente("persecucion", 0.14, 2.0)


## El grupo va por el sendero, a `a` metros de quien juega.
func _acomodar() -> void:
	for q in grupo:
		var z: float = j.position.z + q.get_meta("a") + q.get_meta("atras")
		q.global_position = mundo.empujar(suelo(mundo.eje(z) + q.get_meta("lado"), z), 0.2)
		q.global_position.y = mundo.altura(q.global_position.x, q.global_position.z)
		var t := q.scale
		q.look_at(Vector3(j.position.x, q.global_position.y, j.position.z))
		q.scale = t
		var i := grupo.find(q)
		# unos de pie, otros ya inclinados, como si taparan
		q.poner_pose(["parado", "tapa", "paso_a", "parado", "tapa", "paso_b", "parado"][(i + _cuadro) % 7])
		q.rotation.y += [0.1, -0.25, 0.3, 0.5, -0.4, 0.0, -0.2][i % 7]
	_cuadro += 1 if randf() < 0.12 else 0


func _perseguir(dt: float) -> void:
	if not _corren or grupo.is_empty():
		return
	var antes := j.position.z
	var a: float = grupo[0].get_meta("a")
	var f := -j.cam.global_basis.z
	var ve := f.z > 0.35
	var v := (2.75 if fallos < 2 else 2.2) + 0.09 * (a - 6.0)      # corriendo se escapa; caminando, no
	if ve:
		_mirados += dt
		v = 0.0
		if _mirados > 1.25:
			_mirados = 0.25
			_parpadea(a)
	else:
		_mirados = maxf(0.0, _mirados - dt)
	a += _z_antes - antes if _z_antes != INF else 0.0
	_z_antes = antes
	a = clampf(a - v * dt, 0.0, 16.0)
	# empiezan lejos y son cada vez más; al voltear, se callan todos a la vez
	var sube := smoothstep(15.0, 95.0, _bajado())
	var cerca_ := 1.0 - clampf((a - 1.0) / 11.0, 0.0, 1.0)
	Sonido.ambiente("persecucion", 0.0 if ve else clampf(0.16 + 0.42 * sube + 0.45 * cerca_, 0.0, 0.95), 0.12 if ve else 0.6)
	Sonido.ambiente("tension", 0.55 if ve else 0.22 + 0.30 * sube + 0.25 * cerca_, 0.5)
	if ve:       # clavados donde estaban
		for q in grupo:
			q.set_meta("a", a)
	else:
		for q in grupo:
			q.set_meta("a", a)
		_acomodar()
	j.pila_linterna = lerpf(0.16, 1.0, smoothstep(1.5, 11.0, a))
	if a < 0.9:
		_agarrado = true


var _z_antes := INF
var _cuadro := 0
func _parpadea(a: float) -> void:
	j.encender(false, false)
	Sonido.efecto("clic", 0.4, null, 0.0)
	for q in grupo:
		q.set_meta("a", maxf(a - 3.4, 0.6))
	await esperar(0.22)
	_acomodar()
	for i in 3:
		Sonido.efecto("descalzo_%d" % randi_range(1, 4), 0.8, grupo[0].global_position if not grupo.is_empty() else null, 0.1)
	j.encender(true, false)
	if a - 3.4 < 3.0:
		susto("golpe", 0.7)


func _dejar_de_correr() -> void:
	_corren = false
	j.pila_linterna = 1.0
	Sonido.callar_ambientes(1.4)
	Sonido.ambiente("pajaros", 0.34, 5.0)
	for q in grupo:
		q.queue_free()
	grupo.clear()


## Lo acuestan ahí mismo. Se levanta un poco más arriba, y su forma queda en el sendero.
func _de_nuevo() -> void:
	fallos += 1
	_corren = false
	piloto_ruta.clear()
	Sonido.ambiente("persecucion", 0.0, 0.1)
	var yaw_ := j.yaw
	for i in range(1, grupo.size()):
		grupo[i].visible = false
	var aqui := await te_arropa(grupo[0])
	var z := minf(aqui.z + 16.0, _z0 - 12.0)
	j.colocar(mundo.eje(z), z, suelo(mundo.eje(z - 8.0), z - 8.0, 1.2))
	contorno(aqui.x, aqui.z, yaw_).mostrar(dir.datos.postura, 1.0, fallos)
	j.congelar(false)
	j.puede_camara = true
	j.encender(true, false)
	_z_antes = INF
	await cuadro()
	await cuadro()
	_por_donde()
	_salir_detras(10.0 + 2.0 * fallos)
	await ui.fundir(0.0, 1.0)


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
	if dir.args.has("corre"):        # lo que se ve al voltear: --captura=18 --corre=5   (y hacia abajo, --corre=-1)
		dir.mudar("sendero")
		mundo.poner_tazas(0)
		mundo.piedras.visible = false
		var a := float(dir.args.corre)
		var z := _z0 - (30.0 if a >= 0.0 else -a)
		j.colocar(mundo.eje(z), z, suelo(mundo.eje(z + (6.0 if a >= 0.0 else -8.0)), z + (6.0 if a >= 0.0 else -8.0), 1.35))
		if a >= 0.0:
			_salir_detras(a)
			j.pila_linterna = lerpf(0.16, 1.0, smoothstep(1.5, 11.0, a))
		else:
			_los_de_delante()
			mundo.mezclar_luz("noche", "dia_enorme", smoothstep(LARGO - 34.0, LARGO - 4.0, -a))
		j.encender(true, false)
		return
	mundo.de_dia(1.0)
	j.colocar(0.0, -0.6, Vector3(40, mundo.altura(40, -950) + 90.0, -950))


func _exit_tree() -> void:
	j.fov = 66.0
