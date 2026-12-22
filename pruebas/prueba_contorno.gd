extends Node3D
## Prueba del hito 1: el contorno en perspectiva, con tinta y linterna.
func _ready() -> void:
	var arg := OS.get_cmdline_user_args()
	var modo := arg[0] if arg.size() > 0 else "11"
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.01, 0.012, 0.02)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.25, 0.32, 0.45)
	env.ambient_light_energy = 0.12
	var we := WorldEnvironment.new(); we.environment = env; add_child(we)
	var su := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(30, 30); su.mesh = pm
	var sm := StandardMaterial3D.new(); sm.albedo_color = Color(0.20, 0.23, 0.10); sm.roughness = 1.0
	var nt := NoiseTexture2D.new(); nt.noise = FastNoiseLite.new(); nt.noise.frequency = 0.03; nt.seamless = true
	sm.albedo_texture = nt; sm.uv1_scale = Vector3.ONE * 12
	su.material_override = sm; add_child(su)
	var luna := DirectionalLight3D.new(); luna.light_color = Color(0.55, 0.68, 0.9); luna.light_energy = 0.10
	luna.rotation_degrees = Vector3(-50, 40, 0); luna.shadow_enabled = true; add_child(luna)
	var c := Contorno.new(); add_child(c)
	c.mostrar("mejor_lugar" if modo.begins_with("11") else "jugador_brazo")
	if modo.begins_with("11"):
		var cu: Node3D = load("res://modelos/cuerpo_base.glb").instantiate(); add_child(cu)
	var cam := Camera3D.new(); cam.fov = 60; add_child(cam)
	match modo:
		"11": cam.position = Vector3(0.75, 1.75, 2.3); cam.look_at(Vector3(0.05, 0, -0.05))
		"11b": cam.position = Vector3(2.2, 1.75, 0.9); cam.look_at(Vector3(0.05, 0, -0.05))
		"04": cam.position = Vector3(1.3, 2.5, 1.4); cam.look_at(Vector3(0.0, 0, -0.1))
	var li := SpotLight3D.new(); li.light_color = Color(1, 0.93, 0.8); li.light_energy = 9; li.spot_range = 14; li.spot_angle = 27
	li.spot_angle_attenuation = 1.4; li.shadow_enabled = true; li.position = Vector3(0.18, -0.2, 0.1); cam.add_child(li)
	var q := MeshInstance3D.new(); var qm := QuadMesh.new(); qm.size = Vector2(2, 2); q.mesh = qm
	var mt := ShaderMaterial.new(); mt.shader = load("res://materiales/tinta.gdshader"); mt.render_priority = -100
	q.material_override = mt; q.extra_cull_margin = 16384; cam.add_child(q); q.position.z = -1
	for i in 6: await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://%s.png" % modo)
	get_tree().quit()
