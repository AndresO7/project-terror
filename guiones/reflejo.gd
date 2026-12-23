class_name Reflejo
extends SubViewport
## Reflejo plano, como en los juegos de la época: el mundo se dibuja otra vez, en chico, desde una
## cámara espejada bajo el agua. Un solo plano a la vez: la carretera, los charcos o el lago.
## Lo que va en la capa CAPA_FUERA (la mano, el filtro, la hojarasca) no se refleja.

const CAPA_FUERA := 1 << 9
var cam: Camera3D
var alto := 0.0                 ## altura del plano, en metros
var materiales: Array[ShaderMaterial] = []
static var pausa := false      ## las fotos del autopiloto: entre foto y foto no se dibuja nada


var _turno := 0


func _init() -> void:
	size = Vector2i(480, 270)
	render_target_update_mode = SubViewport.UPDATE_ALWAYS
	positional_shadow_atlas_size = 0
	msaa_3d = Viewport.MSAA_DISABLED
	mesh_lod_threshold = 4.0
	cam = Camera3D.new()
	cam.cull_mask = 0xFFFFF & ~CAPA_FUERA
	add_child(cam)
	process_priority = 100      # después de que se mueva la cámara de quien juega


func usar(m: ShaderMaterial) -> void:
	materiales.append(m)
	m.set_shader_parameter("reflejo", get_texture())
	m.set_shader_parameter("hay_reflejo", 1.0 if Opciones.reflejos else 0.0)


func _ready() -> void:
	Opciones.cambio.connect(func(): encender(Opciones.reflejos))
	encender(Opciones.reflejos)


func encender(si: bool) -> void:
	render_target_update_mode = SubViewport.UPDATE_ALWAYS if si else SubViewport.UPDATE_DISABLED
	for m in materiales:
		m.set_shader_parameter("hay_reflejo", 1.0 if si else 0.0)


func _process(_dt: float) -> void:
	var toca := Opciones.reflejos and not pausa and (get_parent() as Node3D).is_visible_in_tree()
	if toca and Opciones.calidad < 2:        # un cuadro sí y otro no: ondula igual y cuesta la mitad
		_turno = (_turno + 1) % (2 if Opciones.calidad == 1 else 3)
		toca = _turno == 0
	render_target_update_mode = SubViewport.UPDATE_ALWAYS if toca else SubViewport.UPDATE_DISABLED
	if not toca:
		return
	var c := get_parent().get_viewport().get_camera_3d()
	if c == null or c == cam:
		return
	var v := c.get_viewport().get_visible_rect().size
	var alto_px: int = [180, 230, 270][Opciones.calidad]
	var ancho := clampi(int(alto_px * v.x / maxf(v.y, 1.0)), 120, 700)
	if size.x != ancho or size.y != alto_px:
		size = Vector2i(ancho, alto_px)
	var t := c.global_transform
	var e := func(a: Vector3) -> Vector3: return Vector3(a.x, -a.y, a.z)
	# espejada queda zurda: se voltea su eje x y el shader lee la imagen al revés
	cam.global_transform = Transform3D(Basis(-e.call(t.basis.x), e.call(t.basis.y), e.call(t.basis.z)), Vector3(t.origin.x, 2.0 * alto - t.origin.y, t.origin.z))
	cam.fov = c.fov
	cam.keep_aspect = c.keep_aspect
	cam.near = c.near
	cam.far = c.far
	cam.h_offset = -c.h_offset
	cam.v_offset = c.v_offset
