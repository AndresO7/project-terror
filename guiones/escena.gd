class_name Escena
extends Node3D
## Base de las trece escenas. Cada una sabe prepararse, jugarse, y colocarse para sus planos.

var dir: Director
var ui: Interfaz
var j: Jugador
var mundo: Mundo
var conjunto := "bosque"
# lo que el autopiloto mira para jugar sin manos
var piloto_meta: Interactivo
var piloto_ruta: Array[Vector3] = []
var piloto_arrastra := Vector2.ZERO
var piloto_mira: Variant = null
var piloto_linterna := false
var piloto_reloj := false
var piloto_camara := false       ## la cámara arriba y con el visor
var piloto_aire := false         ## aguantar la respiración
var piloto_agacha := false
var piloto_corre := false
var piloto_quieto := false       ## parado donde está, hasta que pase


func preparar() -> void:
	pass


func jugar() -> void:
	pass


## Deja todo quieto y la cámara puesta para la captura NN.
func plano(_n: int) -> void:
	pass


signal nunca

## Al volver al menú la escena sale del árbol con sus esperas a medias. Si una siguiera, su bucle
## giraría sin soltar el cuadro y el juego se colgaría: aquí se queda dormida hasta que la borren.
func _sigue() -> void:
	if not is_inside_tree():
		await nunca


func esperar(s: float) -> void:
	await (Engine.get_main_loop() as SceneTree).create_timer(s, false).timeout
	await _sigue()


func cuadro() -> float:
	await (Engine.get_main_loop() as SceneTree).process_frame
	await _sigue()
	return get_process_delta_time()


## Crea un punto usable, espera a que lo usen y lo quita.
func esperar_uso(pos: Vector3, texto: String, radio := 1.7, ang := 24.0) -> void:
	var i := Interactivo.crear(self, pos, texto, radio, ang)
	piloto_meta = i
	await i.usado
	piloto_meta = null
	i.quitar()


func suelo(x: float, z: float, y := 0.0) -> Vector3:
	return Vector3(x, mundo.altura(x, z) + y, z)


func poner(nodo: Node3D, x: float, z: float, giro := 0.0, y := 0.0) -> Node3D:
	add_child(nodo)
	nodo.position = suelo(x, z, y)
	nodo.rotation.y = giro
	return nodo


func actor(nombre: String, pose: String, x: float, z: float, giro := 0.0, cara := "") -> Actor:
	var a := Actor.crear(self, nombre, pose, cara)
	a.position = suelo(x, z)
	a.rotation.y = giro
	a.suelo = mundo.altura
	return a


func contorno(x: float, z: float, giro := 0.0) -> Contorno:
	var c := Contorno.new()
	c.suelo = mundo.altura
	add_child(c)
	c.position = suelo(x, z)
	c.rotation.y = giro
	return c


## Acomoda un cuerpo acostado a la pendiente del suelo.
func inclinar(a: Node3D) -> void:
	var p := a.position
	var h := 0.55
	var n := Vector3(mundo.altura(p.x - 0.3, p.z) - mundo.altura(p.x + 0.3, p.z), 0.6, 0).normalized()
	var m := Vector3(0, 2 * h, 0)
	m.z = mundo.altura(p.x, p.z - h) - mundo.altura(p.x, p.z + h)
	n = (n + m.normalized() - Vector3.UP).normalized()
	a.basis = Basis(Quaternion(Vector3.UP, n)) * Basis(Vector3.UP, a.rotation.y)
	a.position.y = (mundo.altura(p.x, p.z) + mundo.altura(p.x, p.z - h) * 0.5 + mundo.altura(p.x, p.z + h) * 0.5) / 2.0 - 0.02


## Los que ya no se despiertan: uno al lado del otro, en el claro. Todos en la misma postura.
const POSTURAS_CLARO := [["flaco", -1.72, 0.10], ["muchacho", -0.88, -0.14], ["dee", 0.0, 0.0], ["hamaca", 0.90, 0.16]]
const LUGAR_LIBRE := Vector2(1.72, -0.50)      ## al lado, respecto al claro: una cama hecha


func durmientes(c: Vector2) -> Dictionary:
	var r := {}
	for f in POSTURAS_CLARO:
		r[f[0]] = tapado(f[0], c.x - 0.10 + f[1], c.y - 0.45 + f[2], deg_to_rad(5.0))
	return r


## El agua va a otra hora, y esa hora alumbra: sobre los que duermen cae una luz que viene del lago.
func luz_del_agua(fuerza := 1.0) -> OmniLight3D:
	var c: Vector2 = mundo.CLARO
	var l := OmniLight3D.new()
	l.light_color = Color(0.86, 0.80, 0.72)
	l.light_energy = 10.0 * fuerza
	l.omni_range = 19.0
	l.omni_attenuation = 0.8
	l.shadow_enabled = true
	l.omni_shadow_mode = OmniLight3D.SHADOW_DUAL_PARABOLOID
	l.shadow_normal_bias = 3.0
	add_child(l)
	l.global_position = Vector3(c.x + 2.5, 3.0, c.y - 8.5)
	return l


## Lo que quedó del contorno de la sexta noche: los pies cortados.
func pies(c: Vector2) -> Contorno:
	var k := contorno(c.x - 0.10, c.y - 0.45, deg_to_rad(5.0))
	k.holgura = 0.05
	k.mostrar("mejor_lugar", 1.0, 11)
	k.cortar_todo()
	k._pies.material_override = Materiales.crear("almohada", {"tinte": Color(0.62, 0.58, 0.50)})      # ya viejos, del color de la tierra
	return k


## Una taza servida, con vapor. Nadie la sirvió.
func taza_servida(pos: Vector3, giro := 0.0) -> Node3D:
	var t := Materiales.pieza("cocina", "taza_clara")
	add_child(t)
	t.global_position = pos
	t.rotation.y = giro
	t.add_child(Materiales.pieza("cocina", "cafe"))
	vapor(pos + Vector3(0, 0.10, 0), 0.045, 0.40, Color(0.66, 0.60, 0.50, 0.13), 30)
	return t


## Un sonido en lazo que sale de un punto del mundo.
func fuente(nombre: String, padre: Node3D, vol := 1.0, alcance := 40.0) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	var s: AudioStream = Sonido._stream(nombre).duplicate()
	if s is AudioStreamOggVorbis:
		s.loop = true
	p.stream = s
	p.unit_size = 3.0
	p.max_distance = alcance
	p.volume_db = linear_to_db(vol)
	padre.add_child(p)
	p.play()
	return p


# ------------------------------------------------------------ el miedo
## Un golpe. Fuerte solo si en Opciones están los sustos con sonido: si no, queda el corte de la imagen.
func susto(cual := "golpe", fuerza := 1.0) -> void:
	j.sacudida = maxf(j.sacudida, fuerza)
	if j.camara_arriba:
		j.falla = maxf(j.falla, fuerza)
	Sonido.efecto(cual, (0.85 if Opciones.sustos == 1 else 0.16) * fuerza, null, 0.0)


const LARGOS := {5: 1.03, 7: 1.05, 9: 1.08, 10: 1.12, 11: 1.16, 13: 1.20}
## Alguien tapado hasta la oreja. Asoman el pelo y una mano.
func tapado(nombre: String, x: float, z: float, giro := 0.0, almohada := true) -> Actor:
	var a := actor(nombre, "arropada", x, z, giro, "dormida")
	a.sin_gorro()
	inclinar(a)
	a.respirar(0.013)
	# quien duerme mucho se alarga. Una noche con otra no se nota; de la cuarta a la última, sí
	a.cuerpos["arropada"].scale.z = LARGOS.get(dir.numero, 1.0)
	if almohada:
		var al := Materiales.pieza("cocina", "almohada")
		a.cuerpos["arropada"].add_child(al)
		al.position = Vector3(0.13, -0.075, -0.70)
		al.rotation.y = deg_to_rad(-8.0)
		al.scale = Vector3(0.92, 0.62, 0.92 / a.cuerpos["arropada"].scale.z)
	return a


func quien_en(x: float, z: float, pose := "parado") -> Quien:
	return Quien.nacer(self, j, mundo, x, z, pose)


## Un hueco entre los troncos, a esa distancia y hacia ese lado, que se vea desde donde está quien juega.
func hueco_a_la_vista(hacia: Vector3, dist: float) -> Vector3:
	var o := Vector2(j.global_position.x, j.global_position.z)
	var base := Vector2(hacia.x, hacia.z).normalized()
	for i in 15:
		var a := deg_to_rad(6.0 * ceilf(i / 2.0) * (1.0 if i % 2 else -1.0))
		var q := o + base.rotated(a) * (dist - 0.4 * (i % 3))
		var libre := true
		for ob in mundo.obstaculos:
			var c := Vector2(ob.x, ob.y)
			if Geometry2D.get_closest_point_to_segment(c, o, q).distance_to(c) < ob.z + 0.42:
				libre = false
				break
		if libre:
			return suelo(q.x, q.y)
	return suelo(o.x + base.x * dist, o.y + base.y * dist)


## Alguien parado a lo lejos. Está mientras se lo mira; al quitarle los ojos de encima, ya no. Devuelve si se lo llegó a ver.
func asomar(x: float, z: float, limite := 45.0) -> bool:
	var q := quien_en(x, z)
	q.callar()
	q.mirar_hacia(j.global_position, 10.0)
	var t := 0.0
	var visto := 0.0
	while t < limite:
		var dt := await cuadro()
		t += dt
		var a := lejos_de_la_vista(q.global_position + Vector3(0, 1.3, 0))
		if a < 20.0:
			visto += dt
		elif visto > 0.3 and a > 46.0:
			break
		if visto > 3.0 and q.estado == Quien.FIJO:      # quien se queda mirando lo ve irse, despacio, entre los troncos
			var f := (q.global_position - j.global_position).normalized() * 14.0
			q.oido = 0.0
			q.rondar([suelo(q.global_position.x + f.x, q.global_position.z + f.z)] as Array[Vector3])
			limite = t + 9.0
		if q.distancia() < 6.0:
			break
	q.queue_free()
	return visto > 0.0


## Pasos descalzos detrás de quien camina. Paran cuando uno para, un paso tarde. Al darse vuelta no hay nadie.
var _siguen := false
func seguir_pasos(vol := 0.4) -> void:
	_siguen = true
	var antes := j.position
	var suma := 0.0
	var quieto := 0.0
	var debe := false
	while _siguen:
		var dt := await cuadro()
		var d := Vector2(j.position.x - antes.x, j.position.z - antes.z).length()
		antes = j.position
		var atras := j.global_position + Vector3(sin(j.yaw), 0, cos(j.yaw)) * 3.2
		if d > 0.004:
			suma += d
			quieto = 0.0
			debe = true
			if suma > 0.80:
				suma = 0.0
				Sonido.efecto("descalzo_%d" % randi_range(1, 4), vol, atras, 0.05)
		else:
			quieto += dt
			if debe and quieto > 0.55:
				debe = false
				suma = 0.0
				Sonido.efecto("descalzo_%d" % randi_range(1, 4), vol * 1.25, atras, 0.05)


## Cuántos grados hay entre donde se mira y un punto.
func lejos_de_la_vista(p: Vector3) -> float:
	return rad_to_deg((-j.cam.global_basis.z).angle_to((p - j.cam.global_position).normalized()))


var _cobija: Node3D
## La cobija que sube desde los pies hasta el mentón, vista por quien está acostado mirando hacia sus pies.
## Con manos, las manos no son las tuyas.
func subir_cobija(dur := 2.6, con_manos := true) -> void:
	if _cobija == null:
		_cobija = Materiales.modelo("cobija_pov")
		add_child(_cobija)
	for n in _cobija.find_children("*", "MeshInstance3D", true, false):
		(n as MeshInstance3D).layers = Reflejo.CAPA_FUERA
		if String(n.name).begins_with("mano") or String(n.name).begins_with("brazo"):
			n.visible = con_manos
	var f := -j.cam.global_basis.z
	f.y = 0
	f = f.normalized()
	var ojo := j.global_position + Vector3(0, minf(j.altura_ojos, j.ojos), 0)
	_cobija.global_basis = Basis(Vector3.UP.cross(f), Vector3.UP, f)
	var a := ojo + f * 1.05 + Vector3.DOWN * 0.24
	var b := ojo + f * 0.24 + Vector3.DOWN * 0.155
	_cobija.global_position = a
	_cobija.visible = true
	Sonido.efecto("cobija_1", 0.6)
	var tw := create_tween()
	tw.tween_property(_cobija, "global_position", a.lerp(b, 0.45), dur * 0.38).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_interval(dur * 0.12)
	tw.tween_callback(func(): Sonido.efecto("cobija_2", 0.5))
	tw.tween_property(_cobija, "global_position", b, dur * 0.50).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await tw.finished


func quitar_cobija() -> void:
	if _cobija and is_instance_valid(_cobija):
		_cobija.queue_free()
	_cobija = null


## Te encontró. No pasa nada malo: te acuesta, te tapa y te duermes. Devuelve dónde quedó tu forma.
func te_arropa(q: Quien) -> Vector3:
	j.congelar()
	j.puede_camara = false
	j.levantar_reloj(false)
	var suena := {}
	for n in Sonido._meta:
		if Sonido._meta[n] > 0.0 and not n in ["tension", "persecucion", "latido"]:
			suena[n] = Sonido._meta[n]
	Sonido.callar_ambientes(0.25)
	susto("te_agarra", 1.0)
	q.estado = Quien.FIJO
	q.visible = true
	q.poner_pose("parado")
	q.cara("dormida")
	q.voltear_hacia(null)
	var frente := (q.global_position - j.global_position)
	frente.y = 0
	frente = frente.normalized() if frente.length() > 0.05 else Vector3.FORWARD
	q.global_position = suelo(j.global_position.x + frente.x * 0.62, j.global_position.z + frente.z * 0.62)
	q.rotation.y = atan2(frente.x, frente.z)
	await j.mirar_a(q.global_position + Vector3(0, 1.72, 0), 0.28)
	await esperar(0.55)
	j.subir_camara(false, false)
	j.encender(false, false)
	var aqui := j.position
	_aplastar(aqui)
	Sonido.efecto("tela", 0.5)
	j.bajar_ojos(0.20, 1.5)
	await j.mirar_a(q.global_position + Vector3(0, 2.1, 0), 1.5)
	q.poner_pose("tapa")
	q.global_position = suelo(aqui.x + frente.x * 1.55, aqui.z + frente.z * 1.55)
	q.tararear(0.7)
	j.mirar_a(j.global_position + frente * 1.2 + Vector3(0, 0.42, 0), 0.9)
	subir_cobija(2.6)
	await esperar(1.5)
	await j.parpadear(0.72, 0.9)
	await esperar(0.4)
	await j.parpadear(1.0, 1.0)
	ui.velo.color.a = 1.0
	j.parpado(0.0)
	quitar_cobija()
	await esperar(1.8)
	Sonido.escenario(suena, 2.5)
	return aqui


## Si ahí ya habían brotado de otra vez, acostarse encima los deshace: nunca hay hongos con alguien acostado.
func _aplastar(p: Vector3) -> void:
	for c: Contorno in get_tree().get_nodes_in_group("contorno"):
		if c.get_parent() == self and Vector2(c.global_position.x - p.x, c.global_position.z - p.z).length() < 1.5:
			c.queue_free()


## Una cama hecha en el suelo. Con la esquina abierta, como para que alguien entre.
func tender_cama(x: float, z: float, giro := 0.0) -> Node3D:
	var n := poner(Materiales.modelo("cama"), x, z, giro)
	inclinar(n)
	var al := Materiales.pieza("cocina", "almohada")
	n.add_child(al)
	al.position = Vector3(0, 0.035, -0.78)
	al.scale = Vector3(1.0, 0.75, 0.9)
	return n


func cobija_doblada(x: float, z: float, giro := 0.0) -> Node3D:
	return poner(Materiales.modelo("cobija_doblada"), x, z, giro)


## Hacerse el dormido en una cama libre. Se queda ahí hasta que `sale` diga que ya, o hasta que quien juega se levante.
var acostado := false
func acostarse_en(c: Node3D, mira: Vector3) -> void:
	acostado = true
	j.congelar()
	j.puede_camara = false
	j.subir_camara(false)
	j.encender(false)
	_aplastar(c.position)
	Sonido.efecto("tela", 0.45)
	j.deslizar(c.position.x, c.position.z, 0.7)
	j.bajar_ojos(0.24, 0.8)
	await j.mirar_a(mira, 0.8)
	j.tieso = true
	j.puede_mirar = true
	j.limite_pitch = Vector2(-0.35, 1.2)
	subir_cobija(0.9, false)
	Sonido.efecto("cobija_1", 0.4)


func levantarse_de() -> void:
	j.tieso = false
	quitar_cobija()
	Sonido.efecto("tela", 0.4)
	j.altura_ojos = Jugador.OJOS
	j.limite_pitch = Vector2(-1.45, 1.40)
	acostado = false
	j.congelar(false)
	j.puede_camara = true


# ------------------------------------------------------------ a escondidas
var fallos := 0
var _agarro := false
var _fingiendo := false

## Cruzar sin que oiga. Termina cuando `llego` dice que sí. En las camas libres uno puede hacerse el dormido.
## Si lo encuentra, a quien juega lo acuestan y lo tapan, y sigue desde `vuelve`; cada vez oye un poco menos.
func a_escondidas(q: Quien, camas: Array, vuelve: Vector3, mira: Vector3, llego: Callable) -> void:
	var its: Array[Interactivo] = []
	for c in camas:
		var it := Interactivo.crear(self, c.position + Vector3(0, 0.15, 0), Textos.ui("fingir"), 1.7, 42.0)
		it.usado.connect(_fingir.bind(c, q))
		its.append(it)
	q.encontro.connect(func(): _agarro = true)
	var t := 0.0
	while not llego.call():
		var dt := await cuadro()
		t += dt
		_tensar(q, dt)
		if t > 190.0 and not _fingiendo and not _agarro and q.estado == Quien.RONDA and q.distancia() > 3.5:
			break                  # ya tapó a todos: se va, para que nadie se quede atorado aquí
		if dir.piloto:
			var d := q.distancia()
			piloto_agacha = true
			piloto_aire = d < 7.0 and j.aire > (0.10 if piloto_aire else 0.55)
			piloto_quieto = q.estado == Quien.ESCUCHA and not _fingiendo
		if _agarro and not _fingiendo:
			_agarro = false
			await _otra_vez(q, vuelve, mira)
	piloto_agacha = false
	piloto_aire = false
	piloto_quieto = false
	Sonido.ambiente("tension", 0.0, 2.5)
	for it in its:
		it.quitar()


func _tensar(q: Quien, _dt: float) -> void:
	var v := clampf(1.0 - q.distancia() / 9.0, 0.0, 1.0) * 0.34
	if q.estado in [Quien.ESCUCHA, Quien.VIENE]:
		v = maxf(v, 0.42)
	if absf(v - _tenso) > 0.03:
		_tenso = v
		Sonido.ambiente("tension", v, 0.9)


var _tenso := 0.0
func _otra_vez(q: Quien, vuelve: Vector3, mira: Vector3) -> void:
	fallos += 1
	var ruta := piloto_ruta.duplicate()
	var meta := piloto_meta
	piloto_meta = null
	piloto_ruta.clear()
	var yaw_ := j.yaw
	Sonido.ambiente("tension", 0.0, 0.2)
	var aqui := await te_arropa(q)
	Reloj.hora += 1500.0 if Reloj.andando else 0.0
	j.colocar(vuelve.x, vuelve.z, mira)
	# donde quedó tapado brotó su forma
	contorno(aqui.x, aqui.z, yaw_).mostrar(dir.datos.postura, 1.0, fallos)
	q.oido *= 0.62
	q.alerta = 0.0
	if not q.ronda.is_empty():
		q.global_position = q.ronda[q.ronda.size() / 2]
		q._k = 0
		q.estado = Quien.RONDA if fallos < 4 else Quien.FIJO
		q.visible = fallos < 4            # al cuarto intento ya tapó a todos y se fue
	j.congelar(false)
	j.puede_camara = true
	await cuadro()
	await cuadro()
	if dir.piloto:
		piloto_ruta.assign(_ruta_entera if not _ruta_entera.is_empty() else ruta)
		piloto_meta = meta
	await ui.fundir(0.0, 1.6)


var _ruta_entera: Array[Vector3] = []      ## por si al autopiloto lo agarran: el camino desde el principio


## Acostarse entre los demás. Quien pasa tapando gente ve una cama sin tapar, y viene.
func _fingir(c: Node3D, q: Quien) -> void:
	if _fingiendo or _agarro or q.distancia() < 2.0 and q.estado == Quien.VIENE:
		return
	_fingiendo = true
	piloto_agacha = false
	if j.agachado:
		j.agachado = false
	await acostarse_en(c, c.global_transform * Vector3(0.25, 0.55, 2.2))
	q.escondido = true
	if q.visible and q.estado != Quien.FIJO:
		q.donde = c.position
		q.alerta = 0.0
		q._reloj = 0.0
		q._voz.stop()
		q.estado = Quien.VIENE
	ui.avisar(Textos.ui("aire"))
	var t := 0.0
	var tapo := false
	var antes := Input.is_action_pressed("interactuar")
	while true:
		var dt := await cuadro()
		t += dt
		if dir.piloto:
			piloto_aire = q.distancia() < 4.0 and j.aire > (0.08 if piloto_aire else 0.5)
		if q.estado == Quien.VIENE and q.distancia() < 1.35:
			tapo = true
			if not await _pasa_y_tapa(c, q):
				break
			ui.avisar(Textos.ui("pararte"))
		elif t > 3.0 and not tapo and not q.estado == Quien.VIENE or tapo:
			ui.avisar(Textos.ui("pararte"))
		var aprieta := Input.is_action_pressed("interactuar")
		if (aprieta and not antes and t > 0.8 or dir.piloto and tapo and q.distancia() > 4.5 or dir.piloto and t > 40.0) and not (q.estado == Quien.VIENE and q.distancia() < 3.0):
			break
		antes = aprieta
	ui.avisar("")
	q.escondido = false
	if q.estado == Quien.VIENE:
		q.estado = Quien.RONDA
	levantarse_de()
	_fingiendo = false


## Se inclina, escucha y sube la cobija. Moverse o soltar el aire, ahí, es que lo oiga. Devuelve si lo creyó dormido.
func _pasa_y_tapa(c: Node3D, q: Quien) -> bool:
	q.estado = Quien.FIJO
	Sonido.ambiente("tension", 0.5, 0.4)
	var f := (c.global_basis.z).normalized()        # hacia los pies
	q.global_position = suelo(c.position.x + f.x * 1.30, c.position.z + f.z * 1.30)
	q.rotation.y = atan2(f.x, f.z)
	q.poner_pose("tapa")
	var mal := 0.0
	var t := 0.0
	quitar_cobija()
	subir_cobija(3.4, true)
	while t < 6.2:
		var dt := await cuadro()
		t += dt
		if t > 0.7 and j.ruido > (0.30 if fallos < 2 else 0.6):
			mal += dt
		if mal > 0.45:
			break
		if dir.piloto:
			piloto_aire = j.aire > 0.05
	if mal > 0.45:
		q.cara("vacia")
		q.voltear_hacia(j.cam.global_position)
		quitar_cobija()
		_agarro = true
		return false
	for k in 2:
		Sonido.efecto("golpe_sordo", 0.12, null, 0.0)
		await esperar(0.34)
	q.poner_pose("parado")
	q.alerta = 0.0
	q.tararear(0.7)
	q.estado = Quien.RONDA
	Sonido.ambiente("tension", 0.12, 3.0)
	return true


# ------------------------------------------------------------ el teléfono de la hora
var al_telefono := false
signal colgo

## Deja usable el teléfono de la tienda. Con `trabada`, siempre dice la misma hora.
func telefono(trabada := false) -> Interactivo:
	var t: Node3D = mundo.orilla_.telefono
	var it := Interactivo.crear(self, t.find_child("boca", true, false).global_position, Textos.ui("telefono"), 1.9, 30.0)
	it.usado.connect(_llamar.bind(it, t, trabada))
	return it


## Solo con --telefono: el autopiloto cruza a llamar, para probar las llamadas que son opcionales.
func probar_telefono(tel: Interactivo) -> void:
	if not (dir.piloto and dir.args.has("telefono")):
		return
	piloto_ruta.assign([suelo(1.9, 4.0), suelo(1.7, 8.0), suelo(-1.6, 11.8), suelo(-4.6, 14.5), suelo(tel.global_position.x + 0.1, tel.global_position.z - 1.3)])
	while not piloto_ruta.is_empty():
		await cuadro()
	piloto_meta = tel
	await colgo
	piloto_meta = null
	print("AUTOPILOTO llamó: %s" % Textos.hora(Reloj.hora))


func _llamar(it: Interactivo, t: Node3D, trabada: bool) -> void:
	if al_telefono:
		return
	al_telefono = true
	it.activo = false
	j.congelar()
	var tubo: Node3D = t.find_child("auricular", true, false)
	tubo.visible = false
	var en := it.global_position
	j.mirar_a(en + Vector3(0.08, -0.02, 0), 0.6)
	Sonido.efecto("descolgar", 0.5, null, 0.0)
	await esperar(2.0)
	var sigue := [true]
	var habla := func() -> void:
		var cae := 0.0
		while sigue[0]:
			var seg := 4.0 * 3600.0 if trabada else Reloj.hora + 10.0
			var h := Textos.hora(seg)
			var dura := Sonido.decir_hora(int(seg / 3600.0), int(seg / 60.0) % 60, 0.40, cae)
			ui.poner_linea(Textos.d.hora[0], Textos.d.hora[1] % h)
			ui.quien.visible = true
			await esperar(dura + 0.35)
			if not sigue[0]:
				break
			Sonido.efecto("tono", 0.35, null, 0.0)
			await esperar(1.4)
			ui.poner_linea("", "")
			if trabada:          # cada vez un poco más despacio
				cae = minf(cae + 0.05, 0.35)
			await esperar(0.9)
	habla.call()
	await esperar(6.2 if trabada else 4.0)
	await ui.elegir_de([Textos.ui("colgar")])
	sigue[0] = false
	Sonido.callar_voz()
	ui.poner_linea("", "")
	Sonido.efecto("colgar", 0.5, null, 0.0)
	tubo.visible = true
	await esperar(0.4)
	j.congelar(false)
	al_telefono = false
	it.activo = true
	colgo.emit()


# ------------------------------------------------------------ el final
## El reloj abajo, contando segundos sin que cambie el minuto. Con `fin`, el botón del menú.
func reloj_final() -> void:
	var marco := TextureRect.new()
	marco.texture = Reloj.textura
	marco.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	marco.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	marco.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	marco.offset_left = -92
	marco.offset_right = 92
	marco.offset_top = -210
	marco.offset_bottom = -90
	marco.modulate = Color(0.62, 0.62, 0.58)
	ui.add_child(marco)
	var suena := func(_s: int): Sonido.efecto("tic", 0.35, null, 0.0)
	Reloj.segundo.connect(suena)
	if dir.piloto:
		await esperar(62.0)
		assert(Reloj.texto().begins_with("4:00:"), "el minuto cambió en la pantalla final")
	else:
		await esperar(4.0)
		Partida.terminar()
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		var b := ui.boton(ui, Textos.ui("al_menu"), func():
			get_tree().reload_current_scene(), 34)
		b.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
		b.position += Vector2(60, -80)
		b.modulate.a = 0.75
		await get_tree().create_timer(1e8).timeout
	Reloj.segundo.disconnect(suena)
	Reloj.minuto_trabado = false


## Vapor o humo: láminas suaves que suben. Nunca blanco puro.
func vapor(pos: Vector3, tam := 0.05, alto := 0.28, color := Color(0.62, 0.58, 0.50, 0.16), n := 26) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = n
	p.lifetime = 2.4
	p.preprocess = 3.0
	var m := ParticleProcessMaterial.new()
	m.direction = Vector3.UP
	m.spread = 9.0
	m.initial_velocity_min = alto * 0.35
	m.initial_velocity_max = alto * 0.55
	m.gravity = Vector3(0.02, 0.01, 0)
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	m.emission_sphere_radius = tam * 0.4
	m.scale_min = 0.7
	m.scale_max = 1.5
	m.turbulence_enabled = true
	m.turbulence_noise_strength = 0.03
	m.turbulence_noise_scale = 1.4
	var cs := CurveTexture.new()
	var c := Curve.new()
	c.add_point(Vector2(0, 0.4)); c.add_point(Vector2(1, 1.6))
	cs.curve = c
	m.scale_curve = cs
	var g := Gradient.new()
	g.set_color(0, Color(color, 0.0)); g.set_color(1, Color(color, 0.0))
	g.add_point(0.25, color)
	var gt := GradientTexture1D.new()
	gt.gradient = g
	m.color_ramp = gt
	p.process_material = m
	var q := QuadMesh.new()
	q.size = Vector2(tam, tam * 1.5)
	p.draw_pass_1 = q
	p.material_override = _mat_suave()
	add_child(p)
	p.global_position = pos
	return p


static var _suave: StandardMaterial3D
static func _mat_suave() -> StandardMaterial3D:
	if _suave == null:
		_suave = StandardMaterial3D.new()
		_suave.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_suave.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_suave.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		_suave.vertex_color_use_as_albedo = true
		_suave.disable_receive_shadows = true
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1)); g.set_color(1, Color(1, 1, 1, 0))
		var t := GradientTexture2D.new()
		t.gradient = g
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(0.5, 0.0)
		t.width = 64
		t.height = 64
		_suave.albedo_texture = t
	return _suave


## Los hongos de la canasta, a la vista. Devuelve el nodo de la canasta.
func canasta(x: float, z: float, y := 0.0) -> Node3D:
	var c := Materiales.pieza("cocina", "canasta")
	return poner(c, x, z, 0.6, y)


func echar(canasta_: Node3D, tipo: String) -> void:
	var h: Node3D = Materiales.pieza("hongos", tipo) if tipo != "blanco" else _blanco()
	canasta_.add_child(h)
	var i := canasta_.get_child_count()
	var a := i * 2.4
	var r := 0.0 if i < 3 else 0.075
	h.position = Vector3(cos(a) * r, 0.035 + 0.011 * i, sin(a) * r)
	h.rotation = Vector3(1.2 + 0.3 * sin(a), a, 0.3)


func _blanco() -> Node3D:
	var m := MeshInstance3D.new()
	m.mesh = Contorno.mallas()[randi() % 3]
	m.material_override = Contorno.material_hongo()
	return m
