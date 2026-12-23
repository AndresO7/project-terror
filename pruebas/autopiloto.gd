extends Node
## Juega la demo sin manos: camina hacia lo que la escena pide, aprieta teclas de verdad
## (eventos de entrada) y elige opciones. Falla si una escena no termina o si hubo errores.

class Registro extends Logger:
	var errores: Array[String] = []
	func _log_error(funcion: String, archivo: String, linea: int, codigo: String, razon: String, _ed: bool, tipo: int, _b: Array) -> void:
		if tipo == Logger.ERROR_TYPE_WARNING:
			return
		errores.append("%s:%d %s %s %s" % [archivo, linea, funcion, codigo, razon])

var dir: Director
var reg := Registro.new()
var completas: Array[int] = []
var limite := 420.0            ## segundos de juego por escena
var _t := 0.0
var _escena := 0
var _op_t := 0.0
var _uso_t := 0.0
var _atasco := 0.0
var _pos := Vector3.ZERO
var _lado := 1.0
var _real := 0
var _ini := 0.0
var duraciones := {}
var _foto_t := 0.0
var _fotos := 0
var _regla_t := 0.0
var _vistos := {}              ## escena -> contornos crecidos que se llegaron a ver
var _rotas: Array[String] = [] ## reglas del juego que no se cumplieron
var _mudo := {}                ## escena -> segundos seguidos sin ningún ambiente (el tramo más largo)
var _corte := {}               ## escena -> cuánto tardó en callarse la última vez
var _mudo_t := 0.0
var _bajando := 0.0
var _firma := ""
var _repite := 0
var _reloj := false
var _aire := false
var _corre := false
var _graba: AudioEffectRecord
# --torpe=SEMILLA: juega como alguien que no sabe adónde ir. Se distrae, camina a cualquier lado y aprieta todo.
var _azar: RandomNumberGenerator = null
var _dist_t := 0.0             ## lo que queda de la distracción
var _prox := 3.0               ## cuánto falta para la siguiente
var _dist_rumbo := Vector2.ZERO
var _dist_giro := Vector2.ZERO
var _dist_tecla := 0.0
var _ruta: Array[Vector3] = []   ## la última ruta que pidió la escena, por si hay que volver
var _ruta_t := 0.0               ## cuánto lleva sin llegar a la siguiente parada
var _ruta_mia := false           ## la puso el autopiloto para volver, no la escena
var _ultima := Vector3.ZERO
var _meta_vista: Interactivo = null
var _metas: Array[String] = []   ## cada objetivo nuevo: a cuánto está y cuánto hay que girar para verlo


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	OS.add_logger(reg)
	dir.ui.piloto = true
	Engine.max_fps = 0
	Engine.time_scale = float(dir.args.get("rapidez", "12"))
	_real = Time.get_ticks_msec()
	if dir.args.has("fotos"):
		get_window().mode = Window.MODE_WINDOWED
		get_window().size = Vector2i(800, 450)
		get_viewport().disable_3d = true
		Reflejo.pausa = true
	if dir.args.has("grabar"):        # lo que se oye, en tiempo real: --grabar=ruta.wav (sin --fixed-fps y con --rapidez=1)
		_graba = AudioEffectRecord.new()
		AudioServer.add_bus_effect(0, _graba)
		_graba.set_recording_active(true)
	if dir.args.has("torpe"):
		_azar = RandomNumberGenerator.new()
		_azar.seed = int(dir.args.torpe)
		limite = 600.0      # se distraen, y a algunos los agarran varias veces
	print("AUTOPILOTO empieza, rapidez x%s" % Engine.time_scale)


## Solo se dibujan los cuadros que se guardan: así la demo entera se mira en un par de minutos.
func _foto() -> void:
	var nombre := "%s/e%d-%03d.jpg" % [dir.args.fotos, _escena, _fotos]
	_fotos += 1
	get_viewport().disable_3d = false
	Reflejo.pausa = false
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(nombre, 0.88)
	get_viewport().disable_3d = true
	Reflejo.pausa = true


## La regla que no se negocia: nadie está acostado donde ya brotaron hongos, salvo Dee en la escena 7 (y lo que queda de ella en la 8).
func _mirar_reglas(dt: float) -> void:
	_regla_t -= dt
	if _regla_t <= 0.0:
		_regla_t = 0.1
		# en la cresta el contorno mide casi dos kilómetros y no es un Contorno, sino una raya en el valle
		var mun: Mundo = dir.escena.mundo if dir.escena else null
		if _escena == 12 and mun and "dia" in mun and mun.dia > 0.95 and mun.raya.is_visible_in_tree():
			_vistos.get_or_add(12, {})[mun.raya] = true
		for c: Contorno in get_tree().get_nodes_in_group("contorno"):
			if not c.hay_de_pie() or (mun and "fila" in mun and c == mun.fila):      # la fila del sendero no es de nadie
				continue
			_vistos.get_or_add(_escena, {})[c] = true
			if _escena in [7, 8]:
				continue
			for a: Actor in get_tree().get_nodes_in_group("actor"):
				if a.is_visible_in_tree() and a.pose in ["tabla", "mejor_lugar", "mejor_pijama", "codo", "codo_tapada", "arropada", "tabla_tapada"] and Vector2(a.global_position.x - c.global_position.x, a.global_position.z - c.global_position.z).length() < 1.0:
					_romper("escena %d: hay hongos y %s sigue acostada" % [_escena, a.name])
			if dir.j.ojos < 0.55 and Vector2(dir.j.position.x - c.global_position.x, dir.j.position.z - c.global_position.z).length() < 1.0:
				_romper("escena %d: hay hongos y quien juega sigue acostado (a los %d s)" % [_escena, int(_t / 10.0) * 10])
	# los silencios
	var suena := 0.0
	var pedido := 0.0
	for n in Sonido._amb:
		suena += Sonido.volumen_de(n)
		pedido += Sonido._meta[n]
	if pedido <= 0.0 and suena > 0.002:
		_bajando += dt
		_corte[_escena] = _bajando
	else:
		_bajando = 0.0
	_mudo_t = _mudo_t + dt if suena <= 0.002 else 0.0
	_mudo[_escena] = maxf(_mudo.get(_escena, 0.0), _mudo_t)


func _romper(que: String) -> void:
	if not que in _rotas:
		_rotas.append(que)


func _revisar_reglas() -> void:
	for n in [3, 5, 7, 9, 11, 12]:
		if n in completas and not _vistos.has(n):
			_romper("escena %d: nunca se vio un contorno" % n)
	for n in [6, 7, 13]:
		if n in completas:
			print("AUTOPILOTO silencio en la escena %d: se corta en %.2f s y dura %.1f s" % [n, _corte.get(n, 0.0), _mudo.get(n, 0.0)])
			if _mudo.get(n, 0.0) < 3.0:
				_romper("escena %d: falta el silencio" % n)
	if dir.args.has("metas"):
		for m in _metas:
			print("AUTOPILOTO meta ", m)
	for r in _rotas:
		print("AUTOPILOTO regla rota: ", r)


func empieza(n: int) -> void:
	_ruta.clear()
	_mudo_t = 0.0
	_escena = n
	_reloj = false
	if _aire:
		_aire = false
		_tecla("respirar", false)
	if _corre:
		_corre = false
		_tecla("apurar", false)
	_t = 0.0
	dir.ui.piloto_elige = 0


func termina(n: int) -> void:
	completas.append(n)
	duraciones[n] = _t
	print("AUTOPILOTO escena %d completa en %.0f s de juego" % [n, _t])


func fin() -> void:
	if _graba:
		_graba.set_recording_active(false)
		_graba.get_recording().save_to_wav(dir.args.grabar)
	_revisar_reglas()
	var desde := int(dir.args.get("escena", "1"))
	var bien := completas.size() == dir.hasta() + 1 - desde and reg.errores.is_empty() and _rotas.is_empty()
	var tot := 0.0
	for k in duraciones:
		tot += duraciones[k]
	print("AUTOPILOTO total %.1f min de juego, %.1f s reales" % [tot / 60.0, (Time.get_ticks_msec() - _real) / 1000.0])
	for e in reg.errores:
		print("AUTOPILOTO error: ", e)
	print("AUTOPILOTO RESULTADO: ", "BIEN" if bien else "MAL", " escenas=", completas, " errores=", reg.errores.size(), " reglas rotas=", _rotas.size())
	if dir.args.has("fotos"):
		OS.kill(OS.get_process_id())      # con lavapipe la salida normal a veces se cuelga
	get_tree().quit(0 if bien else 1)


func _tecla(accion: String, si := true) -> void:
	var e := InputEventAction.new()
	e.action = accion
	e.pressed = si
	Input.parse_input_event(e)


## Devuelve true mientras está distraído. Usa los mismos controles que una persona: nada que ella no pueda hacer.
func _distraerse(dt: float) -> bool:
	var j := dir.j
	if _dist_t <= 0.0:
		_prox -= dt
		if _prox > 0.0:
			return false
		_dist_t = _azar.randf_range(0.6, 6.0)
		_prox = _azar.randf_range(1.5, 9.0)
		_dist_rumbo = Vector2.ZERO if _azar.randf() < 0.3 else Vector2.from_angle(_azar.randf() * TAU)
		_dist_giro = Vector2(_azar.randf_range(-260, 260), _azar.randf_range(-90, 90)) if _azar.randf() < 0.8 else Vector2.ZERO
	_dist_t -= dt
	if j.puede_caminar:
		j.piloto_mueve = _dist_rumbo
	var m := InputEventMouseMotion.new()
	m.relative = _dist_giro * dt
	Input.parse_input_event(m)
	_dist_tecla -= dt
	if _dist_tecla <= 0.0:
		_dist_tecla = _azar.randf_range(0.15, 1.2)
		var a: String = ["interactuar", "interactuar", "arrastrar", "linterna", "reloj", "agacharse", "camara", "respirar"][_azar.randi() % 8]
		_tecla(a)
		if a != "arrastrar" or _azar.randf() < 0.5:
			_tecla(a, false)
	if _dist_t <= 0.0:
		_tecla("arrastrar", false)
		_tecla("reloj", false)
		_tecla("respirar", false)
		if j.agachado:
			_tecla("agacharse")
			_tecla("agacharse", false)
	return true


func _process(dt: float) -> void:
	if dir.escena == null or not dir.jugando:
		return
	_t += dt
	_mirar_reglas(dt)
	if dir.args.has("traza") and fmod(_t, 10.0) < dt:      # dónde va, cada diez segundos
		var y := dir.escena
		printerr("TRAZA %d s: en (%.1f, %.1f) ruta=%d meta=%s habla=%s fallos=%d ve=%s a %.2f agachado=%s %s" % [_t, dir.j.position.x, dir.j.position.z, y.piloto_ruta.size(), y.piloto_meta.texto if is_instance_valid(y.piloto_meta) else "-", dir.ui.hablando, y.fallos,
			dir.j.objetivo.texto if is_instance_valid(dir.j.objetivo) else "-", y.piloto_meta.global_position.distance_to(dir.j.cam.global_position) if is_instance_valid(y.piloto_meta) else 0.0, dir.j.agachado,
			get_tree().get_nodes_in_group("actor").filter(func(a): return a is Quien).map(func(a): return "quien(%.1f, %.1f) %d %.2f" % [a.position.x, a.position.z, a.estado, a.alerta])])
	if dir.args.has("fotos"):        # una imagen cada tanto, para mirar lo que vería quien juega
		_foto_t -= dt
		if _foto_t <= 0.0 and _t >= float(dir.args.get("desde", "0")):
			_foto_t = float(dir.args.get("cada", "5"))
			_foto()
	if _t > limite:
		print("AUTOPILOTO: la escena %d no terminó en %.0f s. RESULTADO: MAL" % [_escena, limite])
		for e in reg.errores:
			print("AUTOPILOTO error: ", e)
		var x := dir.escena
		var m: Interactivo = x.piloto_meta if is_instance_valid(x.piloto_meta) else null
		print("AUTOPILOTO trabado en ", dir.j.position, " ruta=", x.piloto_ruta, " meta=", m.global_position if m else null, " activo=", m.activo if m else null,
			" objetivo=", dir.j.objetivo == m, " camina=", dir.j.puede_caminar, " usa=", dir.j.puede_usar, " habla=", dir.ui.hablando, " hora=", Reloj.texto(), " quieto=", x.piloto_quieto, " vel=", dir.j._vel, " obst=", x.mundo.obstaculos.filter(func(o): return Vector2(o.x - dir.j.position.x, o.y - dir.j.position.z).length() < o.z + 0.6), " actores=", get_tree().get_nodes_in_group("actor").filter(func(a): return a.global_position.distance_to(dir.j.position) < 1.5).map(func(a): return [a.name, a.pose, a.get("estado"), a.get("alerta")]),
			" fallos=", x.fallos, " finge=", x._fingiendo, " quien=", get_tree().get_nodes_in_group("actor").filter(func(a): return a is Quien).map(func(a): return [a.position, a.estado, a.alerta, a.visible]))
		get_tree().quit(1)
		return
	var e := dir.escena
	var ui := dir.ui
	var j := dir.j
	j.piloto_mueve = Vector2.ZERO
	if j.position.distance_to(_ultima) > 1.5:      # la escena lo cambió de sitio: la ruta vieja ya no sirve
		_ruta.clear()
		if _ruta_mia:
			e.piloto_ruta.clear()
		_ruta_mia = false
	_ultima = j.position
	if not e.piloto_ruta.is_empty() and (_ruta.is_empty() or _ruta[-1] != e.piloto_ruta[-1]):
		_ruta = e.piloto_ruta.duplicate()
	var m0: Interactivo = e.piloto_meta if is_instance_valid(e.piloto_meta) else null
	if m0 != _meta_vista and m0:
		var v := m0.global_position - j.cam.global_position
		_metas.append("escena %d, %3.0f s: «%s» a %.1f m, hay que girar %.0f°" % [_escena, _t, m0.texto, Vector2(v.x, v.z).length(), rad_to_deg((-j.cam.global_basis.z).angle_to(v.normalized()))])
	_meta_vista = m0
	if _azar and ui.opciones_activas.is_empty() and _distraerse(dt):
		return
	# arrastrar
	if e.piloto_arrastra != Vector2.ZERO:
		if not j.arrastrando:
			_tecla("arrastrar")
		var m := InputEventMouseMotion.new()
		m.relative = e.piloto_arrastra
		Input.parse_input_event(m)
	elif j.arrastrando:
		_tecla("arrastrar", false)
	# opciones
	if not ui.opciones_activas.is_empty():
		_op_t += dt
		if _op_t > 0.8:
			_op_t = 0.0
			# --elige=N recorre las otras ramas; a la tercera vez que sale lo mismo (vender o esperar), la primera opción
			var firma := str(ui.opciones_activas)
			_repite = _repite + 1 if firma == _firma else 0
			_firma = firma
			var cual := int(dir.args.get("elige", ui.piloto_elige)) if _repite < 2 else _repite % ui.opciones_activas.size()
			if _azar and _azar.randf() < 0.5:
				cual = _azar.randi() % ui.opciones_activas.size()
			ui.elegir_ya(clampi(cual, 0, ui.opciones_activas.size() - 1))
		return
	_op_t = 0.0
	if e.piloto_linterna and not j.linterna.visible and j.puede_linterna:
		_tecla("linterna")
	if e.piloto_reloj != _reloj and j.puede_reloj:
		_reloj = e.piloto_reloj
		_tecla("reloj", _reloj)
	if e.piloto_camara != j.camara_arriba and j.tiene_camara and j.puede_camara:
		_tecla("camara")
		_tecla("camara", false)
	elif e.piloto_camara and not j.nocturna and j._cam_t > 0.35:
		_tecla("linterna")
		_tecla("linterna", false)
	if e.piloto_aire != _aire:
		_aire = e.piloto_aire
		_tecla("respirar", _aire)
	if e.piloto_corre != _corre:
		_corre = e.piloto_corre
		_tecla("apurar", _corre)
	if e.piloto_quieto:
		return
	if e.piloto_agacha != j.agachado and j.puede_caminar:
		_tecla("agacharse")
		_tecla("agacharse", false)
	_uso_t -= dt
	if e.piloto_mira != null and j.puede_mirar:
		j.encarar(e.piloto_mira)
	# caminar hasta el objetivo y usarlo
	var meta: Vector3
	var o: Interactivo = e.piloto_meta if is_instance_valid(e.piloto_meta) else null
	if not e.piloto_ruta.is_empty():
		meta = e.piloto_ruta[0]
		if Vector2(meta.x - j.position.x, meta.z - j.position.z).length() < 0.22:
			e.piloto_ruta.pop_front()
			_ruta_t = 0.0
			return
		_ruta_t += dt
		if _azar and _ruta_t > (26.0 if j.agachado else 14.0) and not _ruta.is_empty():      # se cayó del camino: lo empieza otra vez
			_ruta_t = 0.0
			e.piloto_ruta = _ruta.duplicate()
			return
	elif o:
		meta = o.global_position
	elif _azar and not _ruta.is_empty() and j.puede_caminar and Vector2(_ruta[-1].x - j.position.x, _ruta[-1].z - j.position.z).length() > 0.5:
		_ruta_mia = true
		e.piloto_ruta = _ruta.duplicate()      # se alejó: vuelve por donde la escena lo había mandado
		return
	else:
		return
	var d := Vector2(meta.x - j.position.x, meta.z - j.position.z)
	if j.puede_mirar:
		j.encarar(meta if o and e.piloto_ruta.is_empty() else meta + Vector3(0, 1.4, 0))
	var cerca := (o.radio * 0.8) if o and e.piloto_ruta.is_empty() else 0.12
	if d.length() > cerca:
		if j.puede_caminar:
			j.piloto_mueve = Vector2(0, -1)
			if j.position.distance_to(_pos) < 0.02 * maxf(dt * 60.0, 1.0):
				_atasco += dt
			else:
				_atasco = maxf(0.0, _atasco - dt * 2.0)
			if _atasco > 0.6:
				j.piloto_mueve = Vector2(_lado, -0.35)
				if _atasco > 2.4:
					_atasco = 0.0
					_lado = -_lado
			_pos = j.position
	elif o and j.puede_usar and _uso_t <= 0.0 and not ui.hablando and o.activo:
		if j.objetivo == o:
			_uso_t = 0.5
			_tecla("interactuar")
			_tecla("interactuar", false)
