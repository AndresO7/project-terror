class_name Escena
extends Node3D
## Base de las ocho escenas. Cada una sabe prepararse, jugarse, y colocarse para sus planos.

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


func preparar() -> void:
	pass


func jugar() -> void:
	pass


## Deja todo quieto y la cámara puesta para la captura NN.
func plano(_n: int) -> void:
	pass


func esperar(s: float) -> void:
	await get_tree().create_timer(s, false).timeout


func cuadro() -> float:
	await get_tree().process_frame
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


## Vapor o humo: láminas suaves que suben. Nunca blanco puro.
func vapor(pos: Vector3, tam := 0.05, alto := 0.28, color := Color(0.62, 0.58, 0.50, 0.16), n := 14) -> GPUParticles3D:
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
	m.turbulence_noise_strength = 0.06
	m.turbulence_noise_scale = 3.0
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
