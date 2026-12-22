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
	print("AUTOPILOTO empieza, rapidez x%s" % Engine.time_scale)


## Solo se dibujan los cuadros que se guardan: así la demo entera se mira en un par de minutos.
func _foto() -> void:
	var nombre := "%s/e%d-%03d.jpg" % [dir.args.fotos, _escena, _fotos]
	_fotos += 1
	get_viewport().disable_3d = false
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(nombre, 0.88)
	get_viewport().disable_3d = true


## La regla que no se negocia: nadie está acostado donde ya brotaron hongos, salvo Dee en la escena 7 (y lo que queda de ella en la 8).
func _mirar_reglas(dt: float) -> void:
	_regla_t -= dt
	if _regla_t <= 0.0:
		_regla_t = 0.1
		for c: Contorno in get_tree().get_nodes_in_group("contorno"):
			if not c.is_visible_in_tree() or not c.puntos.any(func(p): return p.crece > 0.0):
				continue
			_vistos.get_or_add(_escena, {})[c] = true
			if _escena >= 7:
				continue
			for a: Actor in get_tree().get_nodes_in_group("actor"):
				if a.is_visible_in_tree() and a.pose in ["tabla", "mejor_lugar"] and Vector2(a.global_position.x - c.global_position.x, a.global_position.z - c.global_position.z).length() < 1.0:
					_romper("escena %d: hay hongos y %s sigue acostada" % [_escena, a.name])
			if dir.j.ojos < 0.55 and Vector2(dir.j.position.x - c.global_position.x, dir.j.position.z - c.global_position.z).length() < 1.0:
				_romper("escena %d: hay hongos y quien juega sigue acostado" % _escena)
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
	for n in [3, 5, 7]:
		if n in completas and not _vistos.has(n):
			_romper("escena %d: nunca se vio un contorno" % n)
	for n in [6, 7]:
		if n in completas:
			print("AUTOPILOTO silencio en la escena %d: se corta en %.2f s y dura %.1f s" % [n, _corte.get(n, 0.0), _mudo.get(n, 0.0)])
			if _mudo.get(n, 0.0) < 3.0:
				_romper("escena %d: falta el silencio" % n)
	for r in _rotas:
		print("AUTOPILOTO regla rota: ", r)


func empieza(n: int) -> void:
	_mudo_t = 0.0
	_escena = n
	_t = 0.0
	dir.ui.piloto_elige = 0


func termina(n: int) -> void:
	completas.append(n)
	duraciones[n] = _t
	print("AUTOPILOTO escena %d completa en %.0f s de juego" % [n, _t])


func fin() -> void:
	_revisar_reglas()
	var desde := int(dir.args.get("escena", "1"))
	var bien := completas.size() == int(dir.args.get("hasta", "8")) + 1 - desde and reg.errores.is_empty() and _rotas.is_empty()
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


func _process(dt: float) -> void:
	if dir.escena == null or not dir.jugando:
		return
	_t += dt
	_mirar_reglas(dt)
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
			" objetivo=", dir.j.objetivo == m, " camina=", dir.j.puede_caminar, " usa=", dir.j.puede_usar, " habla=", dir.ui.hablando, " hora=", Reloj.texto())
		get_tree().quit(1)
		return
	var e := dir.escena
	var ui := dir.ui
	var j := dir.j
	j.piloto_mueve = Vector2.ZERO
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
			var cual := int(dir.args.get("elige", ui.piloto_elige)) if _repite < 2 else 0
			ui.elegir_ya(clampi(cual, 0, ui.opciones_activas.size() - 1))
		return
	_op_t = 0.0
	if e.piloto_linterna and not j.linterna.visible and j.puede_linterna:
		_tecla("linterna")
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
			return
	elif o:
		meta = o.global_position
	else:
		return
	var d := Vector2(meta.x - j.position.x, meta.z - j.position.z)
	if j.puede_mirar:
		j.encarar(meta if o and e.piloto_ruta.is_empty() else meta + Vector3(0, 1.4, 0))
	var cerca := (o.radio * 0.8) if o and e.piloto_ruta.is_empty() else 0.3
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
