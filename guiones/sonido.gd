extends Node
## Ambientes que se funden y efectos sueltos, con su mezcla. Todo sale de herramientas/sonido/.
## Tres caminos: Ambiente (estéreo, se ahoga al aguantar la respiración), Bosque (lo que está en un lugar, con eco)
## y Cerca (las manos, la tela, la voz). Al final, un limitador: ningún susto pasa de ahí.

var _amb := {}          ## nombre -> AudioStreamPlayer
var _meta := {}         ## nombre -> volumen lineal buscado
var _vel := {}          ## nombre -> cambio por segundo
var _cache := {}
var _brote_t := 0.0
var ahogo := 0.0        ## 0 se oye todo, 1 como debajo de una almohada
var _ahogo_ya := 0.0
var _filtro: AudioEffectLowPassFilter
var _eco: AudioEffectReverb
# los reproductores se reciclan: crear y borrar nodos en cada paso cuesta más que el sonido
var _libres: Array[AudioStreamPlayer] = []
var _libres3: Array[AudioStreamPlayer3D] = []
var _ocupados := {}     ## reproductor -> segundos que le quedan


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for n in ["Ambiente", "Bosque", "Cerca"]:
		AudioServer.add_bus()
		var i := AudioServer.bus_count - 1
		AudioServer.set_bus_name(i, n)
		AudioServer.set_bus_send(i, "Master")
	_filtro = AudioEffectLowPassFilter.new()
	_filtro.cutoff_hz = 20000.0
	AudioServer.add_bus_effect(AudioServer.get_bus_index("Ambiente"), _filtro)
	_eco = AudioEffectReverb.new()
	_eco.room_size = 0.62
	_eco.damping = 0.72
	_eco.spread = 1.0
	_eco.wet = 0.16
	_eco.dry = 0.95
	_eco.predelay_msec = 42.0
	_eco.predelay_feedback = 0.12
	_eco.hipass = 0.18
	AudioServer.add_bus_effect(AudioServer.get_bus_index("Bosque"), _eco)
	var lim := AudioEffectHardLimiter.new()
	lim.ceiling_db = -0.8
	lim.release = 0.12
	AudioServer.add_bus_effect(0, lim)


## Cuánto eco tiene el lugar: 0 una carpa, 1 un valle.
func espacio(v: float) -> void:
	_eco.room_size = lerpf(0.25, 0.90, v)
	_eco.wet = lerpf(0.06, 0.26, v)


func _stream(nombre: String) -> AudioStream:
	if not _cache.has(nombre):
		var s: AudioStream = null
		for ext in ["ogg", "wav"]:
			var r := "res://sonidos/%s.%s" % [nombre, ext]
			if ResourceLoader.exists(r):
				s = load(r)
				break
		_cache[nombre] = s
		if s == null:
			push_warning("Falta el sonido: " + nombre)
	return _cache[nombre]


## Lleva un ambiente a un volumen (0 a 1) en «dur» segundos. 0 lo apaga.
func ambiente(nombre: String, vol: float, dur := 1.5) -> void:
	if not _amb.has(nombre):
		if vol <= 0.0:
			return
		var s := _stream(nombre)
		if s == null:
			return
		if s is AudioStreamOggVorbis:
			s.loop = true
		var p := AudioStreamPlayer.new()
		p.stream = s
		p.volume_db = -80
		p.bus = &"Cerca" if nombre in ["latido", "jadeo", "visor", "cinta_video", "cinta_rapida"] else &"Ambiente"
		add_child(p)
		_amb[nombre] = p
		_meta[nombre] = 0.0
		p.play(randf() * minf(3.0, s.get_length() * 0.5) if nombre != "latido" else 0.0)
	if is_equal_approx(_meta[nombre], vol):
		return
	_meta[nombre] = vol
	_vel[nombre] = maxf(absf(vol - db_to_linear(_amb[nombre].volume_db)), 0.02) / maxf(dur, 0.02)


func callar_ambientes(dur := 0.8, menos: Array = []) -> void:
	for n in _amb:
		if not n in menos:
			ambiente(n, 0.0, dur)


## Deja sonando solo lo de la lista {nombre: volumen}.
func escenario(lista: Dictionary, dur := 1.5) -> void:
	callar_ambientes(dur, lista.keys())
	for n in lista:
		ambiente(n, lista[n], dur)


## Por dónde va un ambiente, en segundos. Sin sonido (pruebas), el reloj de la máquina.
func posicion(nombre: String) -> float:
	if _amb.has(nombre) and _amb[nombre].playing and not _amb[nombre].stream_paused:
		return _amb[nombre].get_playback_position()
	return Time.get_ticks_msec() * 0.001


func volumen_de(nombre: String) -> float:
	return db_to_linear(_amb[nombre].volume_db) if _amb.has(nombre) else 0.0


## La noche tiene vida: una rama, un búho, algo que pisa hojas, lejos y cada tanto. Nunca es nada.
## Pero cuando hay alguien cerca, los grillos se callan. Quien preste atención lo aprende.
var _vida_t := 12.0
var _callan := 0.0
var _mira_t := 0.0
func _noche(dt: float) -> void:
	var g: float = _meta.get("grillos", 0.0)
	if g <= 0.0:
		return
	_mira_t -= dt
	var c := get_viewport().get_camera_3d()
	if c == null:
		return
	if _mira_t <= 0.0:
		_mira_t = 0.4
		var cerca := false
		for a in get_tree().get_nodes_in_group("actor"):
			if a is Quien and a.is_visible_in_tree() and a.global_position.distance_to(c.global_position) < 15.0:
				cerca = true
		_callan = 1.0 if cerca else 0.0
	_vida_t -= dt
	if _vida_t > 0.0 or _callan > 0.0:
		return
	_vida_t = randf_range(13.0, 32.0)
	var en := c.global_position + Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * randf_range(14.0, 30.0)
	match randi() % 7:
		0, 1:
			efecto("buho", randf_range(0.30, 0.5), en + Vector3(0, 9, 0), 0.03)
		2, 3:
			efecto("rama_%d" % randi_range(1, 3), randf_range(0.35, 0.7), en, 0.08)
		4:
			efecto("madera", 0.4, en + Vector3(0, 5, 0), 0.12)
		_:
			for i in randi_range(2, 4):
				if not is_inside_tree():
					return
				efecto("hojarasca_%d" % randi_range(1, 4), randf_range(0.3, 0.5), en + Vector3(i * 0.5, 0, 0), 0.08)
				await get_tree().create_timer(randf_range(0.25, 0.6)).timeout


func _process(dt: float) -> void:
	_brote_t -= dt
	_noche(dt)
	for n in _amb:
		var p: AudioStreamPlayer = _amb[n]
		var ya := db_to_linear(p.volume_db)
		var meta: float = _meta[n]
		var vel: float = _vel[n]
		if n == "grillos" and meta > 0.0:
			meta *= 1.0 - 0.94 * _callan
			vel = maxf(vel, 0.35 if _callan > 0.0 else 0.03)      # se callan de golpe y vuelven de a poco
		if ya == meta or (meta <= 0.0 and p.stream_paused):
			continue
		var v := move_toward(ya, meta, vel * dt)
		p.volume_db = linear_to_db(maxf(v, 0.0001))
		p.stream_paused = v <= 0.0002 and _meta[n] <= 0.0
	_ahogo_ya = lerpf(_ahogo_ya, ahogo, 1.0 - exp(-dt * 6.0))
	_filtro.cutoff_hz = 20000.0 * pow(0.030, _ahogo_ya)
	if not get_tree().paused:
		for p in _ocupados.keys():
			_ocupados[p] -= dt / maxf(Engine.time_scale, 0.001) if Engine.time_scale > 1.0 else dt
			if _ocupados[p] <= 0.0:
				_ocupados.erase(p)
				p.stop()
				if p is AudioStreamPlayer3D:
					_libres3.append(p)
				else:
					_libres.append(p)


## Efecto suelto. Con «en» suena en ese punto del mundo, con eco y más opaco cuanto más lejos.
func efecto(nombre: String, vol := 1.0, en: Variant = null, tono := 0.06) -> Node:
	var s := _stream(nombre)
	if s == null:
		return null
	var p: Node
	if en is Vector3:
		if _libres3.is_empty():
			var q := AudioStreamPlayer3D.new()
			q.bus = &"Bosque"
			q.unit_size = 4.0
			q.max_distance = 60.0
			q.attenuation_filter_cutoff_hz = 3200.0
			q.attenuation_filter_db = -20.0
			add_child(q)
			_libres3.append(q)
		p = _libres3.pop_back()
	else:
		if _libres.is_empty():
			var q := AudioStreamPlayer.new()
			q.bus = &"Cerca"
			add_child(q)
			_libres.append(q)
		p = _libres.pop_back()
	p.stream = s
	p.volume_db = linear_to_db(maxf(vol, 0.0001))
	p.pitch_scale = randf_range(1.0 - tono, 1.0 + tono)
	if en is Vector3:
		p.global_position = en
	p.play()
	_ocupados[p] = s.get_length() / p.pitch_scale + 0.3
	return p


## Una pisada: cinco por suelo, y nunca la misma dos veces seguidas.
var _pie := 0
func paso(suelo: String, vol: float, en: Variant = null) -> void:
	_pie = (_pie + randi_range(1, 4)) % 5
	efecto("%s_%d" % [suelo, _pie + 1], vol, en, 0.07)


## La hora por teléfono, pegada con pedazos de cinta, como la de verdad. Devuelve cuánto dura.
func decir_hora(h: int, m: int, vol: float, lento := 0.0) -> float:
	var partes: Array[String] = ["voz_al", "voz_seran", "voz_h%d" % (posmod(h - 1, 12) + 1)]
	if m == 0:
		partes.append("voz_m0")
	elif m <= 30 or m in [40, 50]:
		partes.append_array(["voz_y", "voz_m%d" % m])
	else:
		partes.append_array(["voz_y", "voz_m%d" % (m / 10 * 10), "voz_y", "voz_m%d" % (m % 10)])
	var t := 0.0
	_llamada += 1
	var esta := _llamada
	for i in partes.size():
		var s := _stream(partes[i])
		if s == null:
			continue
		get_tree().create_timer(maxf(t, 0.01), false).timeout.connect(func():
			if esta != _llamada:
				return
			var p: AudioStreamPlayer = efecto(partes[i], vol, null, 0.0)
			if p:
				p.pitch_scale = 1.0 - lento)
		t += s.get_length() / (1.0 - lento) + [0.10, 0.02, 0.10, 0.0, 0.0, 0.0, 0.0][i]
	return t


## Calla la voz de la hora, si está a media frase.
var _llamada := 0
func callar_voz() -> void:
	_llamada += 1
	for p in _ocupados:
		if p is AudioStreamPlayer and p.stream and p.stream.resource_path.get_file().begins_with("voz_"):
			p.stop()


## Cinta que se despega: muy suave, muchas veces.
func brote(en: Vector3) -> void:
	if _brote_t > 0.0:
		return
	_brote_t = randf_range(0.035, 0.075)
	efecto("cinta_%d" % randi_range(1, 4), randf_range(0.35, 0.7), en, 0.18)
