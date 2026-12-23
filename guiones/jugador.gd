class_name Jugador
extends Node3D
## Primera persona: caminar, apurar el paso, agacharse, usar, linterna, reloj y la cámara de video. Sin saltar.
## Hace ruido al moverse y al respirar, y hay quien oye.

signal mirando_reloj(si: bool)

const OJOS := 1.60
const OJOS_AGACHADO := 0.92
const INFRA := 0.42

var mundo: Mundo
var ui: Interfaz
var cam: Camera3D
var linterna: SpotLight3D
var rebote: OmniLight3D
var filtro: ShaderMaterial
var yaw := 0.0
var pitch := 0.0
var puede_mirar := true
var puede_caminar := true
var puede_usar := true
var puede_reloj := true
var puede_linterna := true
var pesadez := 0.0              ## 0 normal, 1 la mirada y los pies pesan (el musgo)
var velocidad := 1.75
var puede_apurar := true
var apuro := 0.0                 ## 0 paso normal, 1 apurado (Mayús)
var ojos := OJOS
var altura_ojos := OJOS
var agachado := false
var limite_yaw := Vector2(-INF, INF)
var limite_pitch := Vector2(-1.45, 1.40)
var objetivo: Interactivo
var arrastre := Vector2.ZERO     ## movimiento del ratón de este cuadro mientras se mantiene el clic
var arrastrando := false
var captura_arrastre := false    ## la escena usa el arrastre y la cámara no gira
var brazo: Node3D
var reloj_arriba := false
var piloto_mueve := Vector2.ZERO
var piloto_usa := false
var _brazo_t := 0.0
var _paso_t := 0.0
var _vaiven := 0.0
var _vel := Vector2.ZERO
var _giro_pend := Vector2.ZERO
var _atraso := Vector2.ZERO      ## la linterna va en la mano: llega un poco después que los ojos
var fov := 66.0                  ## se cierra un poco cuando hay algo que mirar
# la cámara de video
signal grabando(si: bool)
var tiene_camara := false
var puede_camara := true
var camara_arriba := false
var nocturna := false
var pila := 1.0
var pilas := 2                   ## las de repuesto
var acerca := 0.0                ## 0 a 1
var falla := 0.0                 ## la cinta se arruga: las escenas la suben de golpe y baja sola
var infra: OmniLight3D
var _cam_t := 0.0
var _noc_t := 0.0
var _noc_puesto := -1.0
# el ruido que se hace, y el aire
var pila_linterna := 1.0         ## lo que alumbra la linterna: las escenas la bajan cuando hay alguien cerca
var ruido := 0.0                 ## 0 nada, 1 a la carrera. Quien arropa oye esto
var aire := 1.0
var aguanta := false
var cansancio := 0.0            ## de correr
var tieso := false               ## acostado haciéndose el dormido: mover la cabeza también suena
var puede_aguantar := true
var _golpe := 0.0                ## un ruido suelto (una rama, un respiro) que se va apagando
var _lat := 0.0
var sacudida := 0.0


func _ready() -> void:
	cam = Camera3D.new()
	cam.fov = 66
	cam.near = 0.03
	cam.far = 140
	cam.cull_mask = 0xFFFFF & ~Ambiente.CAPA_AGUA
	add_child(cam)
	linterna = SpotLight3D.new()
	linterna.light_color = Color(1.0, 0.91, 0.74)
	linterna.light_energy = 7.0
	linterna.spot_range = 17.0
	linterna.spot_attenuation = 1.1
	linterna.spot_angle = 27.0
	linterna.spot_angle_attenuation = 1.1
	linterna.shadow_enabled = true
	linterna.shadow_bias = 0.03
	linterna.position = Vector3(0.20, -0.22, 0.05)
	linterna.rotation = Vector3(deg_to_rad(3.0), deg_to_rad(1.5), 0)
	linterna.visible = false
	cam.add_child(linterna)
	rebote = OmniLight3D.new()          # la luz que devuelve el suelo
	rebote.light_color = Color(0.85, 0.80, 0.62)
	rebote.light_energy = 0.0
	rebote.omni_range = 1.6
	rebote.position = Vector3(0.05, -0.16, 0.02)
	cam.add_child(rebote)
	infra = OmniLight3D.new()           # lo que alumbra el visor. Redonda: un foco justo en la cámara el motor lo corta por la mitad
	infra.light_color = Color(0.9, 1.0, 0.9)
	infra.light_energy = INFRA
	infra.omni_range = 22.0
	infra.omni_attenuation = 1.15
	infra.shadow_enabled = false
	infra.visible = false
	cam.add_child(infra)
	var q := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(2, 2)
	q.mesh = qm
	filtro = ShaderMaterial.new()
	filtro.shader = load("res://materiales/pantalla.gdshader")
	filtro.render_priority = -100
	q.material_override = filtro
	q.extra_cull_margin = 16384
	q.position.z = -1
	q.layers = Reflejo.CAPA_FUERA
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cam.add_child(q)
	brazo = Node3D.new()
	cam.add_child(brazo)
	var m := Materiales.modelo("mano_reloj")
	m.basis = Basis(Vector3(0, -1, 0), Vector3(0, 0, 1), Vector3(-1, 0, 0))
	brazo.add_child(m)
	var cara: Node3D = m.find_child("cara_reloj", true, false)
	var lcd := MeshInstance3D.new()
	var lq := QuadMesh.new()
	lq.size = Vector2(0.0330, 0.0202)
	lcd.mesh = lq
	lcd.rotation.x = -PI / 2
	lcd.material_override = Materiales.crear("lcd", {"textura": Reloj.textura, "grano_fuerza": 0.0, "rugosidad": 0.98, "emision": Color(1, 1, 1), "emision_fuerza": 0.0})
	cara.add_child(lcd)
	for h in brazo.find_children("*", "VisualInstance3D", true, false):
		(h as VisualInstance3D).layers = Reflejo.CAPA_FUERA
	brazo.visible = false
	_poner_brazo(0.0)
	Opciones.cambio.connect(func(): filtro.set_shader_parameter("brillo", Opciones.brillo))
	filtro.set_shader_parameter("brillo", Opciones.brillo)


func parpado(v: float) -> void:
	filtro.set_shader_parameter("parpado", v)
	Contorno.parpado(v)


## Le quita el color y la luz a la imagen, de 0 a 1: así se apaga el último día.
func apagar_color(v: float) -> void:
	filtro.set_shader_parameter("apaga", v)


func parpadear(meta: float, dur: float) -> void:
	var tw := create_tween()
	var ini: float = filtro.get_shader_parameter("parpado") if filtro.get_shader_parameter("parpado") != null else 0.0
	tw.tween_method(parpado, ini, meta, dur).set_trans(Tween.TRANS_SINE)
	await tw.finished


func colocar(x: float, z: float, mira: Vector3, ojos_ := OJOS) -> void:
	position = Vector3(x, mundo.pisar(x, z, 1e3 if false else mundo.altura(x, z)), z)
	altura_ojos = ojos_
	ojos = ojos_
	agachado = false
	limite_yaw = Vector2(-INF, INF)
	limite_pitch = Vector2(-1.45, 1.40)
	_vel = Vector2.ZERO
	cam.position = Vector3(0, ojos, 0)
	fov = 66.0
	cam.fov = 66.0
	encarar(mira)
	_aplicar()


func encarar(p: Vector3) -> void:
	var a := _angulos(p)
	yaw = a.x
	pitch = a.y


func _angulos(p: Vector3) -> Vector2:
	var d := p - (global_position + Vector3(0, ojos, 0))
	return Vector2(atan2(-d.x, -d.z), atan2(d.y, Vector2(d.x, d.z).length()))


var _fin_pos: Variant = null       ## adónde va el cuerpo si se está deslizando
var _fin_ojos := -1.0

## Lleva la mirada a un punto en «dur» segundos. Si el cuerpo se está moviendo, apunta desde donde va a quedar.
func mirar_a(p: Vector3, dur := 0.8) -> void:
	var o := global_position
	if _fin_pos != null:
		o = Vector3(_fin_pos.x, mundo.altura(_fin_pos.x, _fin_pos.y), _fin_pos.y)
	var v := p - (o + Vector3(0, _fin_ojos if _fin_ojos > 0.0 else ojos, 0))
	var a := Vector2(atan2(-v.x, -v.z), atan2(v.y, Vector2(v.x, v.z).length()))
	var y0 := yaw
	var p0 := pitch
	var dy := wrapf(a.x - yaw, -PI, PI)
	var tw := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_method(func(t: float):
		yaw = y0 + dy * t
		pitch = lerpf(p0, a.y, t), 0.0, 1.0, dur)
	await tw.finished


## Mueve los ojos a una altura (arrodillarse, sentarse, pararse).
func bajar_ojos(h: float, dur := 0.7) -> void:
	var tw := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_fin_ojos = h
	tw.tween_property(self, "altura_ojos", h, dur)
	await tw.finished
	_fin_ojos = -1.0


func deslizar(x: float, z: float, dur := 0.7) -> void:
	var tw := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	var ini := position
	_fin_pos = Vector2(x, z)
	tw.tween_method(func(t: float):
		position.x = lerpf(ini.x, x, t)
		position.z = lerpf(ini.z, z, t), 0.0, 1.0, dur)
	await tw.finished
	_fin_pos = null


func congelar(si := true) -> void:
	puede_caminar = not si
	puede_mirar = not si
	puede_usar = not si


func encender(si: bool, sonar := true) -> void:
	if linterna.visible != si and sonar:
		Sonido.efecto("linterna", 0.5)
	linterna.visible = si


func _input(e: InputEvent) -> void:
	if get_tree().paused:
		return
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or (e is InputEventMouseMotion and ui and ui.piloto):
		var r: Vector2 = e.relative
		if arrastrando or captura_arrastre and arrastrando:
			arrastre += r
		if puede_mirar and not (captura_arrastre and arrastrando):
			_giro_pend += Vector2(r.x, -r.y if Opciones.invertir else r.y) * 0.0021 * Opciones.sensibilidad
	elif e.is_action_pressed("arrastrar"):
		arrastrando = true
	elif e.is_action_released("arrastrar"):
		arrastrando = false
	elif e.is_action_pressed("camara") and tiene_camara and puede_camara:
		subir_camara(not camara_arriba)
	elif e.is_action_pressed("linterna") and camara_arriba and _cam_t > 0.3:
		ver_de_noche(not nocturna)
	elif e.is_action_pressed("linterna") and puede_linterna:
		encender(not linterna.visible)
	elif camara_arriba and (e.is_action_pressed("acercar") or e.is_action_pressed("alejar")):
		acerca = clampf(acerca + (0.2 if e.is_action_pressed("acercar") else -0.2), 0.0, 1.0)
		Sonido.efecto("zoom", 0.16, null, 0.03)
	elif e.is_action_pressed("reloj") and puede_reloj:
		levantar_reloj(true)
	elif e.is_action_released("reloj") and puede_reloj:
		levantar_reloj(false)
	elif e.is_action_pressed("agacharse") and puede_caminar:
		agachado = not agachado
		altura_ojos = OJOS_AGACHADO if agachado else OJOS


func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("interactuar") and puede_usar and objetivo and is_instance_valid(objetivo) and not get_tree().paused:
		if ui.opciones_activas.is_empty() and not ui.hablando:
			var o := objetivo
			objetivo = null
			o.usar()
			get_viewport().set_input_as_handled()


# ------------------------------------------------------------ la cámara
func subir_camara(si: bool, sonar := true) -> void:
	if si == camara_arriba:
		return
	camara_arriba = si
	if si and reloj_arriba:
		levantar_reloj(false)
	if sonar:
		Sonido.efecto("camara_sube" if si else "camara_baja", 0.4, null, 0.0)
	if not si:
		acerca = 0.0
	Sonido.ambiente("cinta_video", 0.16 if si else 0.0, 0.3)
	Sonido.ambiente("visor", 0.10 if si and nocturna else 0.0, 0.25)
	grabando.emit(si)


func ver_de_noche(si: bool) -> void:
	nocturna = si
	Sonido.efecto("visor_prende" if si else "clic", 0.35, null, 0.0)
	Sonido.ambiente("visor", 0.10 if si and camara_arriba else 0.0, 0.25)


func dar_camara(si := true) -> void:
	tiene_camara = si
	if not si:
		subir_camara(false, false)
		_cam_t = 0.0
		_noc_t = 0.0
		_poner_video()


func _poner_video() -> void:
	filtro.set_shader_parameter("video", _cam_t)
	filtro.set_shader_parameter("nocturna", _noc_t)
	if _noc_t != _noc_puesto:
		_noc_puesto = _noc_t
		RenderingServer.global_shader_parameter_set("visor", _noc_t)
	filtro.set_shader_parameter("pila", pila)
	filtro.set_shader_parameter("falla", falla)
	infra.visible = _noc_t > 0.01
	infra.light_energy = INFRA * _noc_t * lerpf(0.25, 1.0, smoothstep(0.0, 0.12, pila))
	Contorno.de_noche(_noc_t)


func _camara(dt: float) -> void:
	_cam_t = move_toward(_cam_t, 1.0 if camara_arriba else 0.0, dt / 0.22)
	_noc_t = 1.0 if camara_arriba and nocturna and _cam_t > 0.6 else 0.0
	falla = maxf(0.0, falla - dt * 1.4)
	if _noc_t > 0.0:
		pila = maxf(0.0, pila - dt / 210.0)
		if pila <= 0.0 and pilas > 0:
			pilas -= 1
			pila = 1.0
			falla = 0.8
			Sonido.efecto("visor_prende", 0.35, null, 0.0)
	_poner_video()
	if ui:
		ui.video(_cam_t, nocturna, pila, pilas, acerca)


# ------------------------------------------------------------ el ruido y el aire
## Un ruido suelto, de 0 a 1: pisar una rama, soltar el aire.
func sonar(fuerza: float) -> void:
	_golpe = maxf(_golpe, fuerza)


func _respirar(dt: float, giro: float) -> void:
	var quiere := puede_aguantar and Input.is_action_pressed("respirar") and aire > 0.0
	if quiere and not aguanta and aire > 0.15:
		aguanta = true
		Sonido.efecto("toma_aire", 0.32, null, 0.03)
	elif aguanta and not quiere:
		aguanta = false
		var ahogo := 1.0 - aire
		Sonido.efecto("suelta_aire", 0.22 + 0.45 * ahogo, null, 0.03)
		sonar(0.12 + 0.75 * ahogo * ahogo)
	aire = clampf(aire - dt / 13.0 if aguanta else aire + dt / 6.0, 0.0, 1.0)
	Sonido.ahogo = 0.55 if aguanta else 0.0
	Sonido.ambiente("latido", clampf((1.0 - aire) * 0.75, 0.0, 0.6) if aguanta or aire < 0.8 else 0.0, 0.5)
	# correr cansa: el jadeo sube en unos segundos, tarda en irse y también se oye
	cansancio = clampf(cansancio + dt * (apuro * _vel.length() / maxf(velocidad, 0.1) / 9.0 if apuro > 0.5 else -1.0 / 11.0), 0.0, 1.0)
	Sonido.ambiente("jadeo", 0.0 if aguanta or cansancio < 0.28 else 0.34 * smoothstep(0.25, 1.0, cansancio), 0.7)
	_golpe = maxf(0.0, _golpe - dt * 0.9)
	var pasos := clampf(_vel.length() / maxf(velocidad, 0.1), 0.0, 1.6)
	var r := pasos * (0.16 if agachado else 0.46) + 0.34 * apuro * minf(pasos, 1.0)
	if tieso:
		r = clampf(giro * 9.0, 0.0, 0.8)
	r += 0.0 if aguanta else 0.10 + 0.10 * smoothstep(0.4, 1.0, cansancio)
	ruido = lerpf(ruido, maxf(r, _golpe), 1.0 - exp(-dt * 8.0))


func levantar_reloj(si: bool) -> void:
	if si != reloj_arriba:
		reloj_arriba = si
		Sonido.efecto("tela", 0.18)
		mirando_reloj.emit(si)


func _poner_brazo(t: float) -> void:
	var s := t * t * (3.0 - 2.0 * t)
	brazo.position = Vector3(-0.17, -0.40, -0.26).lerp(Vector3(0.056, -0.022, -0.150), s)
	brazo.rotation = Vector3(-0.9, 0.5, 0.9).lerp(Vector3(-0.10, 0.10, 0.16), s)


func _process(dt: float) -> void:
	if mundo == null:
		return
	# mirada, con el palo derecho del mando si hay
	var palo := Vector2(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X), Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y))
	if palo.length() > 0.18 and puede_mirar:
		if captura_arrastre and Input.is_action_pressed("arrastrar"):
			arrastre += palo * 620.0 * dt
		else:
			_giro_pend += Vector2(palo.x, -palo.y if Opciones.invertir else palo.y) * 2.4 * dt * Opciones.sensibilidad
	var toma := 1.0 if pesadez <= 0.0 else 1.0 - exp(-dt * lerpf(22.0, 1.6, pesadez))
	var g := _giro_pend * toma
	_giro_pend -= g
	if puede_mirar:
		yaw = clampf(yaw - g.x, limite_yaw.x, limite_yaw.y)
		pitch = clampf(pitch - g.y, limite_pitch.x, limite_pitch.y)
	# pasos
	var d := Vector2.ZERO
	if puede_caminar:
		d = Input.get_vector("izquierda", "derecha", "adelante", "atras")
		if piloto_mueve != Vector2.ZERO:
			d = piloto_mueve
	var quiere := 1.0 if puede_apurar and not agachado and Input.is_action_pressed("apurar") and d.y < -0.1 else 0.0
	apuro = move_toward(apuro, quiere, dt * 2.2)
	var v := velocidad * (0.55 if agachado else 1.0) * lerpf(1.0, 0.38, pesadez) * (1.0 + 0.55 * apuro)
	_vel = _vel.lerp(d.limit_length() * v, 1.0 - exp(-dt * lerpf(9.0, 2.0, pesadez)))
	var falta := dt
	while falta > 0.0 and _vel.length() > 0.02:      # subpasos: igual a cualquier velocidad de simulación
		var h := minf(falta, 0.05)
		falta -= h
		var m := Vector3(_vel.x, 0, _vel.y).rotated(Vector3.UP, yaw) * h
		var p := mundo.empujar(position + m)
		for a: Actor in get_tree().get_nodes_in_group("actor"):      # nadie se atraviesa
			if not a.is_visible_in_tree() or a.acostado():
				continue
			var q := Vector2(p.x - a.global_position.x, p.z - a.global_position.z)
			if q.length() < 0.55 and q.length() > 0.001:
				q = q.normalized() * 0.55
				p.x = a.global_position.x + q.x
				p.z = a.global_position.z + q.y
		p.y = position.y
		var y := mundo.pisar(p.x, p.z, position.y)
		position.x = p.x
		position.z = p.z
		position.y = lerpf(position.y, y, 1.0 - exp(-h * 11.0)) if absf(y - position.y) < 1.2 else y
		_paso_t += m.length()
		_vaiven += m.length()
	if _vel.length() <= 0.02:
		position.y = lerpf(position.y, mundo.pisar(position.x, position.z, position.y), 1.0 - exp(-dt * 11.0))
	if _paso_t > 0.68 + 0.22 * apuro:
		_paso_t = 0.0
		Sonido.paso(mundo.suelo_de(position.x, position.z, position.y), (0.20 + 0.12 * apuro) * lerpf(1.0, 0.35, pesadez) * (0.5 if agachado else 1.0))
	_camara(dt)
	_respirar(dt, g.length() / maxf(dt, 0.0001) * 0.016)
	var cerrar := lerpf(1.0, lerpf(0.86, 0.30, acerca), _cam_t)
	cam.fov = lerpf(cam.fov, (fov + 3.0 * apuro) * cerrar, 1.0 - exp(-dt * (7.0 if _cam_t > 0.0 else 1.6)))
	sacudida = maxf(0.0, sacudida - dt * 1.8)
	ojos = lerpf(ojos, altura_ojos, 1.0 - exp(-dt * 9.0))
	_aplicar()
	# reloj
	var meta := 1.0 if reloj_arriba else 0.0
	_brazo_t = move_toward(_brazo_t, meta, dt / 0.5)
	brazo.visible = _brazo_t > 0.0
	_poner_brazo(_brazo_t)
	brazo.position.y += sin(Time.get_ticks_msec() * 0.0013) * 0.0016
	rebote.light_energy = lerpf(rebote.light_energy, _brazo_t * (0.30 if linterna.visible else 0.10), 1.0 - exp(-dt * 6.0))
	_atraso = (_atraso + g).limit_length(0.16) * exp(-dt * 7.0)
	linterna.rotation = Vector3(deg_to_rad(3.0) + _atraso.y * 0.7 + 0.004 * sin(_vaiven * 9.2), deg_to_rad(1.5) + _atraso.x * 0.7 + 0.006 * sin(_vaiven * 4.6), 0)
	linterna.light_energy = 9.5 * pila_linterna * (1.0 + 0.015 * sin(Time.get_ticks_msec() * 0.021))
	_buscar_objetivo()


func _aplicar() -> void:
	var b := minf(_vel.length() / velocidad, 1.4)
	cam.position = Vector3(0.012 * sin(_vaiven * 4.6) * b, ojos + 0.016 * sin(_vaiven * 9.2) * b, 0)
	var ti := Time.get_ticks_msec() * 0.001
	var mano := 0.0035 * _cam_t + 0.030 * sacudida * sacudida      # el pulso
	cam.rotation = Vector3(pitch + mano * (sin(ti * 2.3) + 0.6 * sin(ti * 5.1 + 1.0) + sacudida * sin(ti * 41.0)),
		yaw + mano * (sin(ti * 1.7 + 2.0) + 0.5 * sin(ti * 4.3) + sacudida * sin(ti * 37.0 + 1.0)), 0.6 * mano * sin(ti * 1.3))


func _buscar_objetivo() -> void:
	objetivo = null
	if not puede_usar or ui == null or not ui.opciones_activas.is_empty():
		if ui:
			ui.usar_texto("")
		return
	var o := cam.global_position
	var f := -cam.global_basis.z
	var mejor := 1e9
	for i: Interactivo in get_tree().get_nodes_in_group("interactivo"):
		if not i.activo or not i.is_inside_tree():
			continue
		var d := i.global_position - o
		var plano := Vector2(d.x, d.z).length()
		if plano > i.radio:
			continue
		var a := rad_to_deg(f.angle_to(d.normalized()))
		if a > i.angulo:
			continue
		var nota := a / i.angulo + plano / i.radio * 0.4
		if nota < mejor:
			mejor = nota
			objetivo = i
	ui.usar_texto(objetivo.texto if objetivo and objetivo.texto != "" and not ui.hablando else "")


func punto_mirado(y := 0.0) -> Vector3:
	var o := cam.global_position
	var f := -cam.global_basis.z
	if f.y > -0.02:
		return o + f * 6.0
	return o + f * ((y - o.y) / f.y)
