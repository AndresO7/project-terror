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
const POSTURAS_CLARO := [["flaco", -1.52, 0.10], ["muchacho", -0.78, -0.14], ["dee", 0.0, 0.0], ["hamaca", 0.80, 0.16], ["senora", 1.60, -0.08]]

func durmientes(c: Vector2) -> Dictionary:
	var r := {}
	for f in POSTURAS_CLARO:
		var pose := "mejor_pijama" if f[0] == "dee" else "mejor_lugar"
		var a := actor(f[0], pose, c.x - 0.10 + f[1], c.y - 0.45 + f[2], deg_to_rad(5.0), "dormida")
		inclinar(a)
		a.respirar(0.010)
		r[f[0]] = a
	return r


## El agua va a otra hora, y esa hora alumbra: sobre los que duermen cae una luz que viene del lago.
func luz_del_agua(fuerza := 1.0) -> OmniLight3D:
	var c: Vector2 = mundo.CLARO
	var l := OmniLight3D.new()
	l.light_color = Color(0.86, 0.80, 0.72)
	l.light_energy = 7.0 * fuerza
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
			var h := "las cuatro en punto" if trabada else Textos.hora(Reloj.hora + 10.0)
			var p: AudioStreamPlayer = Sonido.efecto("voz_hora", 0.40, null, 0.0)
			if p:
				p.pitch_scale = 1.0 - cae
			ui.poner_linea(Textos.d.hora[0], Textos.d.hora[1] % h)
			ui.quien.visible = true
			await esperar(3.7)
			if not sigue[0]:
				break
			Sonido.efecto("tono", 0.35, null, 0.0)
			await esperar(1.4)
			ui.poner_linea("", "")
			if trabada:          # cada vez un poco más despacio
				cae = minf(cae + 0.05, 0.35)
			await esperar(0.9)
	habla.call()
	await esperar(5.2 if trabada else 3.0)
	await ui.elegir_de([Textos.ui("colgar")])
	sigue[0] = false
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
