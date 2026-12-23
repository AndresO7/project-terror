class_name Actor
extends Node3D
## Un personaje de poses fijas: un cuerpo por pose y una cabeza con varias caras.
## Entre poses hay un corte. Solo se mueven la respiración, los ojos y poco más.

var quien := ""
var pose := ""
var cuerpos := {}
var cabeza: Node3D
var expresion := ""
var _mat_respira: Array[ShaderMaterial] = []
var _cuadros: Array = []
var _t := 0.0
var camino: Array[Vector3] = []
var paso := 0
var vel := 0.75
var _pausa := 0.0
var suelo := Callable()
var _giro_cabeza := Vector2.ZERO
var _meta_cabeza := Vector2.ZERO
var _base_cabeza := Basis.IDENTITY
var accesorios := {}
var _espera := 0.0


static func crear(padre: Node, nombre: String, pose_ini: String, cara := "") -> Actor:
	var a := Actor.new()
	a.quien = nombre
	a.name = nombre
	padre.add_child(a)
	a.add_to_group("actor")
	a.cabeza = Materiales.modelo(nombre + "_cabeza")
	a.poner_pose(pose_ini)
	a.cara(cara if cara != "" else ("neutra" if nombre == "dee" else "seria"))
	return a


func poner_pose(p: String) -> void:
	if p == pose:
		return
	if not cuerpos.has(p):
		var c := Materiales.modelo("%s_%s" % [quien, p])
		add_child(c)
		cuerpos[p] = c
	for k in cuerpos:
		cuerpos[k].visible = k == p
	pose = p
	var ancla: Node3D = cuerpos[p].find_child("cabeza", true, false)
	if cabeza.get_parent():
		cabeza.get_parent().remove_child(cabeza)
	ancla.add_child(cabeza)
	for k in accesorios:
		_colgar(k)


func hueso(nombre: String) -> Node3D:
	return cuerpos[pose].find_child(nombre, true, false)


## Cuelga un objeto de un vacío (agarre_i, agarre_d, almohada, taza). Sigue entre poses si existe.
func colgar(vacio: String, objeto: Node3D, donde := Transform3D.IDENTITY) -> void:
	accesorios[vacio] = objeto
	objeto.transform = donde
	_colgar(vacio)


func _colgar(vacio: String) -> void:
	var o: Node3D = accesorios[vacio]
	var h := hueso(vacio)
	if o.get_parent():
		o.get_parent().remove_child(o)
	if h:
		h.add_child(o)
	else:
		add_child(o)
	o.visible = h != null


func soltar(vacio: String) -> void:
	if accesorios.has(vacio):
		accesorios[vacio].queue_free()
		accesorios.erase(vacio)


## Quien duerme se quita el gorro: tapado, solo se le ve el pelo.
func sin_gorro(si := true) -> void:
	for n in cabeza.find_children("gorr*", "MeshInstance3D", true, false):
		n.visible = not si


func cara(e: String) -> void:
	expresion = e
	for n in cabeza.find_children("*", "MeshInstance3D", true, false):
		if n.name.begins_with("cara_") or n.name.begins_with("ojos_"):
			n.visible = n.name.ends_with("_" + e)


## Respiración: infla el pecho unos milímetros.
func respirar(amplitud := 0.006) -> void:
	for m in cuerpos[pose].find_children("arriba", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		for i in mi.mesh.get_surface_count():
			var mat := (mi.get_surface_override_material(i) as ShaderMaterial).duplicate() as ShaderMaterial
			mat.set_shader_parameter("respira", amplitud)
			mat.set_shader_parameter("respira_centro", mi.mesh.get_aabb().get_center())
			mat.set_shader_parameter("respira_radio", 0.28)
			mi.set_surface_override_material(i, mat)


## Gira la cabeza en grados (lado, arriba).
func girar_cabeza(lado: float, arriba := 0.0) -> void:
	_meta_cabeza = Vector2(deg_to_rad(lado), deg_to_rad(arriba))


## Camina en cuadros sueltos, como animación de recortes, por un circuito.
func pasear(puntos: Array[Vector3], cuadros := ["camina_a", "camina_b"], v := 0.75) -> void:
	camino = puntos
	_cuadros = cuadros
	vel = v
	paso = 0
	for c in cuadros:
		poner_pose(c)


func acostado() -> bool:
	return pose in ["tabla", "media", "sentada", "mejor_lugar", "mejor_pijama", "codo", "codo_tapada", "volante", "al_volante", "arropada", "rodillas", "tapa"]


func _process(dt: float) -> void:
	_giro_cabeza = _giro_cabeza.lerp(_meta_cabeza, 1.0 - exp(-dt * 5.0))
	cabeza.basis = Basis.from_euler(Vector3(_giro_cabeza.y, _giro_cabeza.x, 0))
	if camino.is_empty():
		return
	if _pausa > 0.0:
		_pausa -= dt
		return
	var meta := camino[paso]
	var d := meta - global_position
	d.y = 0
	if d.length() < 0.12:
		paso = (paso + 1) % camino.size()
		_pausa = randf_range(0.6, 2.4) if randf() < 0.45 else 0.0
		return
	# si alguien está en medio espera, muy serio, a que se quite; un rato después lo rodea
	var cam := get_viewport().get_camera_3d()
	if cam:
		var c := cam.global_position - global_position
		c.y = 0
		if c.length() < 1.15 and c.normalized().dot(d.normalized()) > 0.2:
			_espera += dt
			if _espera > 3.5:
				_espera = 0.0
				paso = (paso + 1) % camino.size()
			return
	_t += dt
	var i := int(_t / 0.42) % _cuadros.size()
	poner_pose(_cuadros[i])
	rotation.y = lerp_angle(rotation.y, atan2(-d.x, -d.z), 1.0 - exp(-dt * 4.0))
	global_position += d.normalized() * minf(vel * dt, d.length())
	var y := float(suelo.call(global_position.x, global_position.z)) if suelo.is_valid() else 0.0
	global_position.y = y + absf(sin(_t / 0.42 * PI)) * 0.018
