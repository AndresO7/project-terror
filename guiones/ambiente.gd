class_name Ambiente
extends Node3D
## Lo que hay en el aire: cielo, bancos de niebla, hojas que caen y polvo en la luz.
## Sigue a quien mira; cada luz de Mundo.LUCES dice cuánto de cada cosa.

var mundo: Mundo
var _cielo: ShaderMaterial
var _bruma: ShaderMaterial
var _bancos: Array[MeshInstance3D] = []
var hojas: CPUParticles3D
var polvo: CPUParticles3D
var _mat_polvo: StandardMaterial3D


func _init(m: Mundo) -> void:
	mundo = m
	var domo := MeshInstance3D.new()
	var e := SphereMesh.new()
	e.radius = 1.0
	e.height = 2.0
	e.radial_segments = 32
	e.rings = 16
	domo.mesh = e
	_cielo = ShaderMaterial.new()
	_cielo.shader = load("res://materiales/cielo.gdshader")
	_cielo.set_shader_parameter("nubes", Materiales.tex("nubes"))
	_cielo.set_shader_parameter("bosque", Materiales.tex("bosque_lejos"))
	domo.material_override = _cielo
	domo.extra_cull_margin = 16384
	domo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(domo)
	_bruma = ShaderMaterial.new()
	_bruma.shader = load("res://materiales/bruma.gdshader")
	_bruma.set_shader_parameter("nubes", Materiales.tex("nubes"))
	hojas = _hojas()
	polvo = _polvo()


## Bancos de niebla en puntos fijos: Vector4(x, z, ancho, alto).
func bancos(lista: Array) -> void:
	for b in lista:
		var mi := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2.ONE
		mi.mesh = q
		mi.material_override = _bruma
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.extra_cull_margin = 8.0
		mi.layers = Reflejo.CAPA_FUERA
		add_child(mi)
		mi.scale = Vector3(b.z, b.w, 1)
		mi.position = Vector3(b.x, maxf(mundo.altura(b.x, b.y), -1.5) + b.w * 0.36, b.y)
		_bancos.append(mi)


func _hojas() -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = 26
	p.lifetime = 9.0
	p.preprocess = 9.0
	p.local_coords = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(11, 1.5, 11)
	p.direction = Vector3(0.4, -1, 0.1)
	p.spread = 25.0
	p.gravity = Vector3(0.02, -0.03, 0.0)
	p.initial_velocity_min = 0.45
	p.initial_velocity_max = 0.85
	p.angular_velocity_min = -90.0
	p.angular_velocity_max = 90.0
	p.angle_max = 360.0
	p.particle_flag_rotate_y = true
	p.scale_amount_min = 0.7
	p.scale_amount_max = 1.2
	p.mesh = Materiales.malla("plantas", "hoja_1")
	var m := Materiales.crear("hojas", {"deja_pasar": 0.9})
	p.material_override = m
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.layers = Reflejo.CAPA_FUERA
	add_child(p)
	return p


func _polvo() -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = 90
	p.lifetime = 7.0
	p.preprocess = 7.0
	p.local_coords = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(5, 1.6, 5)
	p.direction = Vector3(1, 0.3, 0.2)
	p.spread = 180.0
	p.gravity = Vector3(0, -0.004, 0)
	p.initial_velocity_min = 0.02
	p.initial_velocity_max = 0.09
	var q := QuadMesh.new()
	q.size = Vector2(0.011, 0.011)
	p.mesh = q
	_mat_polvo = StandardMaterial3D.new()
	_mat_polvo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat_polvo.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	_mat_polvo.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat_polvo.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	_mat_polvo.distance_fade_min_distance = 0.4
	_mat_polvo.distance_fade_max_distance = 1.2
	p.material_override = _mat_polvo
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.layers = Reflejo.CAPA_FUERA
	add_child(p)
	return p


func poner(l: Dictionary, sol_dir: Vector3) -> void:
	_cielo.set_shader_parameter("alto", l.cielo)
	_cielo.set_shader_parameter("bajo", l.bajo)
	_cielo.set_shader_parameter("nube", l.nube)
	_cielo.set_shader_parameter("halo", l.halo)
	_cielo.set_shader_parameter("niebla", l.niebla[0])
	_cielo.set_shader_parameter("nublado", l.nublado)
	_cielo.set_shader_parameter("estrellas", l.estrellas)
	_cielo.set_shader_parameter("sol", sol_dir)
	_bruma.set_shader_parameter("color", (l.niebla[0] as Color) * 1.15)
	_bruma.set_shader_parameter("fuerza", l.bruma)
	for b in _bancos:
		b.visible = l.bruma > 0.01
	polvo.visible = l.polvo > 0.01
	_mat_polvo.albedo_color = Color(0.62, 0.50, 0.32, 0.55 * l.polvo)


func _process(_dt: float) -> void:
	var c := get_viewport().get_camera_3d()
	if c == null:
		return
	var p := c.global_position
	hojas.global_position = p + Vector3(0, 5.5, 0)
	polvo.global_position = p + Vector3(0, 0.3, 0) - c.global_transform.basis.z * 2.0
