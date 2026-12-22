extends Node
## Ambientes que se funden y efectos sueltos. Todo sale de herramientas/sonido/sintesis.py.

var _amb := {}          ## nombre -> AudioStreamPlayer
var _meta := {}         ## nombre -> volumen lineal buscado
var _vel := {}          ## nombre -> cambio por segundo
var _cache := {}
var _brote_t := 0.0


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
		var s := _stream(nombre)
		if s == null:
			return
		if s is AudioStreamOggVorbis:
			s.loop = true
		var p := AudioStreamPlayer.new()
		p.stream = s
		p.volume_db = -80
		add_child(p)
		_amb[nombre] = p
		_meta[nombre] = 0.0
		p.play(randf() * 3.0)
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


func _process(dt: float) -> void:
	_brote_t -= dt
	for n in _amb:
		var p: AudioStreamPlayer = _amb[n]
		var v := move_toward(db_to_linear(p.volume_db), _meta[n], _vel[n] * dt)
		p.volume_db = linear_to_db(maxf(v, 0.0001))
		p.stream_paused = v <= 0.0002 and _meta[n] <= 0.0


## Efecto suelto. Con «en» suena en ese punto del mundo.
func efecto(nombre: String, vol := 1.0, en: Variant = null, tono := 0.06) -> Node:
	var s := _stream(nombre)
	if s == null:
		return null
	var p: Node
	if en is Vector3:
		p = AudioStreamPlayer3D.new()
		p.unit_size = 4.0
		p.max_distance = 60.0
	else:
		p = AudioStreamPlayer.new()
	p.stream = s
	p.volume_db = linear_to_db(maxf(vol, 0.0001))
	p.pitch_scale = randf_range(1.0 - tono, 1.0 + tono)
	add_child(p)
	if en is Vector3:
		p.global_position = en
	p.play()
	get_tree().create_timer(s.get_length() / p.pitch_scale + 0.3, true, false, true).timeout.connect(p.queue_free)
	return p


## Cinta que se despega: muy suave, muchas veces.
func brote(en: Vector3) -> void:
	if _brote_t > 0.0:
		return
	_brote_t = randf_range(0.035, 0.075)
	efecto("cinta_%d" % randi_range(1, 4), randf_range(0.35, 0.7), en, 0.18)
