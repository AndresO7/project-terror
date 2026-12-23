class_name Quien
extends Actor
## Quien arropa. Camina dormido, con la cabeza acostada sobre el hombro. No ve: oye.
## Lo único que hace es acostar y tapar. En pantalla nadie le pone nombre.

signal encontro                      ## llegó hasta quien juega
signal oyo                           ## se detuvo a escuchar

enum {FIJO, RONDA, ESCUCHA, VIENE, TAPA}

var j: Jugador
var mundo_: Mundo
var estado := FIJO
var ronda: Array[Vector3] = []
var tareas := {}                     ## índice de la ronda -> segundos que se queda tapando ahí
var oido := 1.0
var andar := 0.62                    ## metros por segundo en la ronda
var venir := 1.05                    ## cuando va hacia un ruido: más que agachado, menos que caminando
var alerta := 0.0
var donde := Vector3.ZERO            ## donde oyó algo
var escondido := false               ## quien juega está acostado entre los demás: hay que oírle la respiración
var tararea := true
var _k := 0
var _reloj := 0.0
var _paso_q := 0.0
var _voz: AudioStreamPlayer3D
var _aire: AudioStreamPlayer3D
var _prox_nota := 2.0


static func nacer(padre: Node3D, jug: Jugador, m: Mundo, x: float, z: float, pose_ini := "parado") -> Quien:
	var a := Quien.new()
	a.quien = "quien"
	a.name = "quien"
	padre.add_child(a)
	a.add_to_group("actor")
	a.j = jug
	a.mundo_ = m
	a.suelo = m.altura
	a.cabeza = Materiales.modelo("quien_cabeza")
	a.poner_pose(pose_ini)
	a.cara("dormida")
	a.position = Vector3(x, m.altura(x, z), z)
	a._aire = a._fuente("respira_quien", 0.55, 9.0)
	a._voz = AudioStreamPlayer3D.new()
	a._voz.unit_size = 2.6
	a._voz.max_distance = 34.0
	a._voz.bus = &"Bosque"
	a.add_child(a._voz)
	a._voz.position.y = 1.7
	return a


func _fuente(nombre: String, vol: float, alcance: float) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	var s: AudioStream = Sonido._stream(nombre)
	if s is AudioStreamOggVorbis:
		s = s.duplicate()
		s.loop = true
	p.stream = s
	p.unit_size = 1.2
	p.max_distance = alcance
	p.volume_db = linear_to_db(vol)
	add_child(p)
	p.position.y = 1.7
	p.play()
	return p


## Más oscuro, más alto, la tela sucia de otra manera: para cuando son varios y no parezcan copias.
func otro(k: int) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 71 + k * 13
	var g := r.randf_range(0.26, 0.62)
	oscuro = Color(g, g * r.randf_range(0.90, 1.0), g * r.randf_range(0.82, 1.08))
	scale = Vector3(r.randf_range(0.90, 1.04), r.randf_range(0.86, 1.10), r.randf_range(0.90, 1.04))
	_hombro = [1.0, 0.45, 0.8, 0.3, 1.1, 0.6, 0.9][k % 7]
	_tenir()


var oscuro := Color.WHITE
func _tenir() -> void:
	if oscuro == Color.WHITE:
		return
	for m: MeshInstance3D in cuerpos[pose].find_children("*", "MeshInstance3D", true, false):
		if String(m.name).begins_with("arriba") or String(m.name).begins_with("brazo"):
			m.material_override = null
			for i in m.mesh.get_surface_count():
				var a: ShaderMaterial = m.get_active_material(i)
				if a and not a.has_meta("oscuro"):
					a = a.duplicate()
					a.set_meta("oscuro", true)
					var t: Variant = a.get_shader_parameter("tinte")
					a.set_shader_parameter("tinte", oscuro * (t if t is Color else Color.WHITE))
					m.set_surface_override_material(i, a)


func poner_pose(p: String) -> void:
	super.poner_pose(p)
	_tenir()


func callar() -> void:
	tararea = false
	_voz.stop()


## Cuatro notas. Nunca la última.
func tararear(vol := 0.8) -> void:
	_voz.stream = Sonido._stream("tarareo_grave")
	_voz.volume_db = linear_to_db(vol)
	_voz.pitch_scale = randf_range(0.97, 1.0)
	_voz.play()


func rondar(puntos: Array[Vector3], tareas_ := {}) -> void:
	ronda = puntos
	tareas = tareas_
	_k = 0
	estado = RONDA


func distancia() -> float:
	return Vector2(j.global_position.x - global_position.x, j.global_position.z - global_position.z).length()


func mirar_hacia(p: Vector3, dt: float, rapido := 3.0) -> void:
	rotation.y = lerp_angle(rotation.y, atan2(-(p.x - global_position.x), -(p.z - global_position.z)), 1.0 - exp(-dt * rapido))


func _andar(meta: Vector3, v: float, dt: float) -> bool:
	var d := meta - global_position
	d.y = 0
	if d.length() < 0.15:
		return true
	_t += dt * v / 0.62
	poner_pose("paso_a" if int(_t / 0.62) % 2 == 0 else "paso_b")
	mirar_hacia(meta, dt)
	var p := global_position + d.normalized() * minf(v * dt, d.length())
	p = mundo_.empujar(p, 0.2)
	p.y = mundo_.altura(p.x, p.z) + absf(sin(_t / 0.62 * PI)) * 0.012
	global_position = p
	_paso_q += v * dt
	if _paso_q > 0.62:
		_paso_q = 0.0
		Sonido.efecto("descalzo_%d" % randi_range(1, 4), 0.55, global_position, 0.05)
	return false


var _ojos_en: Variant = null
## Voltea la cara hacia un punto, sin levantar la cabeza del hombro.
func voltear_hacia(p: Variant) -> void:
	_ojos_en = p


func _girar_la_cabeza(dt: float) -> void:
	var meta := Basis.IDENTITY
	if _ojos_en != null:
		var ancla := (cabeza.get_parent() as Node3D).global_basis.orthonormalized()
		var f: Vector3 = (_ojos_en - cabeza.global_position).normalized()
		var lado := Vector3.UP.cross(f).normalized()
		meta = ancla.inverse() * Basis.looking_at(f, (Vector3.UP * 0.35 + lado * _hombro).normalized())
	else:
		_giro_cabeza = _giro_cabeza.lerp(_meta_cabeza, 1.0 - exp(-dt * 1.7))
		meta = Basis.from_euler(Vector3(_giro_cabeza.y, _giro_cabeza.x, 0))
	cabeza.quaternion = cabeza.quaternion.slerp(meta.get_rotation_quaternion(), 1.0 - exp(-dt * (2.6 if _ojos_en != null else 6.0)))


var _hombro := 1.0
func _process(dt: float) -> void:
	_girar_la_cabeza(dt)
	if expresion == "vacia" and j:       # en el visor, los ojos devuelven la luz como los de un animal
		for m in cabeza.find_children("ojos_vacia*", "MeshInstance3D", true, false):
			for i in (m as MeshInstance3D).mesh.get_surface_count():
				(m.get_surface_override_material(i) as ShaderMaterial).set_shader_parameter("emision_fuerza", 0.9 * j._noc_t)
	if estado == FIJO or j == null:
		return
	# el oído: cuánto ruido, y qué tan cerca
	var d := distancia()
	var alcance := 2.2 if escondido else 5.0
	var oye := j.ruido * oido / (1.0 + pow(d / alcance, 2.0))
	if escondido and d > 2.6:
		oye = 0.0
	alerta = clampf(alerta + (oye - 0.085) * dt * (2.6 if oye > 0.085 else 2.0), 0.0, 1.3)
	if tararea and estado == RONDA:
		_prox_nota -= dt
		if _prox_nota <= 0.0:
			_prox_nota = randf_range(9.0, 15.0)
			tararear()
	match estado:
		RONDA:
			if alerta > 0.32:
				estado = ESCUCHA
				_reloj = 0.0
				_voz.stop()
				donde = j.global_position
				poner_pose("parado")
				oyo.emit()
				return
			if ronda.is_empty():
				return
			if _andar(ronda[_k], andar, dt):
				var cuanto := float(tareas.get(_k, 0.0))
				if cuanto > 0.0:
					estado = TAPA
					_reloj = cuanto
					poner_pose("rodillas")
					Sonido.efecto("cobija_1", 0.5, global_position)
				_k = (_k + 1) % ronda.size()
		TAPA:
			_reloj -= dt
			if fmod(_reloj, 1.9) < dt:
				Sonido.efecto("cobija_%d" % randi_range(1, 3), 0.42, global_position)
			if alerta > 0.5 or _reloj <= 0.0:
				estado = RONDA
				poner_pose("parado")
		ESCUCHA:
			_reloj += dt
			var r := j.global_position - global_position
			girar_cabeza(clampf(rad_to_deg(angle_difference(rotation.y, atan2(-r.x, -r.z))), -55.0, 55.0), 0.0)
			if j.ruido > 0.25:
				donde = j.global_position
			if alerta > 1.0 and _reloj > 1.1:
				estado = VIENE
				_reloj = 0.0
				Sonido.efecto("oyo", 0.6, global_position)
			elif _reloj > 3.2 and alerta < 0.45 or _reloj > 6.5:
				girar_cabeza(0.0, 0.0)
				alerta = minf(alerta, 0.2)
				estado = RONDA
		VIENE:
			_reloj += dt
			if j.ruido > 0.22 and not escondido or alerta > 1.0:
				donde = j.global_position
			girar_cabeza(0.0, 0.0)
			if d < 0.95 and (alerta > 0.25 or not escondido):
				estado = FIJO
				encontro.emit()
				return
			if _andar(donde, venir, dt):
				poner_pose("parado")
				if _reloj > 4.0 and alerta < 0.5:
					alerta = 0.0
					estado = RONDA
