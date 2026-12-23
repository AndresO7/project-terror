class_name Materiales
## Cambia los materiales simples de los .glb por los del juego, según su nombre.

const T := "res://materiales/texturas/"
const TABLA := {
	"piel": {"rugosidad": 0.72, "grano_fuerza": 0.10, "grano_tam": 0.12},
	"ojo": {"rugosidad": 0.25, "grano_fuerza": 0.0, "especular": 0.5},
	"pelo": {"rugosidad": 0.92, "grano_fuerza": 0.2, "grano_tam": 0.08},
	"pelo_barba": {"rugosidad": 0.92, "grano_fuerza": 0.2, "grano_tam": 0.08},
	"gorra": {"tejido": "tejido", "tejido_tam": 0.04, "tejido_fuerza": 0.3},
	"lana_gorro": {"franja": 1.0, "franja_color": "#8a3b2a", "franja_luz": 2.1, "franja_a": Vector3(0.060, 9, 9), "franja_aw": Vector3(0.0075, -1, -1), "tejido": "tejido", "tejido_tam": 0.10, "tejido_fuerza": 0.85, "rugosidad": 0.93},
	"lana_chompa": {"franja": 1.0, "franja_color": "#c2a372", "franja_luz": 4.0, "franja_a": Vector3(-0.150, -0.205, -0.095), "franja_aw": Vector3(0.022, 0.008, 0.008), "franja_b": Vector2(0.12, 0.16), "franja_bw": Vector2(0.017, 0.006), "tejido": "tejido", "tejido_tam": 0.13, "tejido_fuerza": 0.85, "rugosidad": 0.93},
	"mezclilla": {"tejido": "tejido", "tejido_tam": 0.03, "tejido_fuerza": 0.35, "grano_tam": 0.25},
	"medias": {"tejido": "tejido", "tejido_tam": 0.05, "tejido_fuerza": 0.6},
	"cuero": {"rugosidad": 0.6, "grano_fuerza": 0.3, "grano_tam": 0.15},
	"pijama_patitos": {"tinte": Color(0.70, 0.74, 0.76), "patron": "patitos", "patron_tam": 0.15, "patron_fuerza": 0.34, "tejido": "tejido", "tejido_tam": 0.05, "tejido_fuerza": 0.35},
	"pijama_rayas": {"tinte": Color(0.66, 0.64, 0.62), "patron": "rayas", "patron_tam": 0.17, "patron_fuerza": 0.38, "tejido": "tejido", "tejido_tam": 0.05, "tejido_fuerza": 0.4},
	"pijama_lunares": {"tinte": Color(0.62, 0.58, 0.55), "tejido": "tejido", "tejido_tam": 0.06, "tejido_fuerza": 0.6},
	"pijama_cuadros": {"tinte": Color(0.66, 0.60, 0.58), "patron": "cuadros", "patron_tam": 0.16, "patron_fuerza": 0.42, "tejido": "tejido", "tejido_tam": 0.05, "tejido_fuerza": 0.4},
	"pijama_ovejas": {"tinte": Color(0.68, 0.70, 0.66), "patron": "cuadros", "patron_tam": 0.21, "patron_fuerza": 0.30, "tejido": "tejido", "tejido_tam": 0.05, "tejido_fuerza": 0.4},
	"pijama_cohetes": {"tinte": Color(0.62, 0.66, 0.70), "patron": "rayas", "patron_tam": 0.12, "patron_fuerza": 0.26, "tejido": "tejido", "tejido_tam": 0.05, "tejido_fuerza": 0.4},
	"calzon_largo": {"tinte": Color(0.72, 0.66, 0.62), "tejido": "tejido", "tejido_tam": 0.05, "tejido_fuerza": 0.6},
	"franela": {"tinte": "#6d7548", "patron": "cuadros", "patron_tam": 0.13, "patron_fuerza": 0.75, "tejido": "tejido", "tejido_tam": 0.03, "tejido_fuerza": 0.25},
	"franela_roja": {"patron": "rayas", "patron_tam": 0.20, "patron_fuerza": 0.6, "grano_fuerza": 0.0},
	"franela_lisa": {"tejido": "tejido", "tejido_tam": 0.06, "tejido_fuerza": 0.45},
	"manta": {"tejido": "tejido", "tejido_tam": 0.05, "tejido_fuerza": 0.55, "rugosidad": 1.0, "especular": 0.0},
	"camison": {"tejido": "tejido", "tejido_tam": 0.05, "tejido_fuerza": 0.4, "rugosidad": 1.0, "especular": 0.0},
	"ojo_quien": {"rugosidad": 0.15, "grano_fuerza": 0.0, "especular": 0.6, "emision": Color(0.80, 1.0, 0.84), "emision_fuerza": 0.0},
	"corteza": {"se_inclina": 1.0, "textura": "corteza", "rugosidad": 1.0, "especular": 0.0, "grano_fuerza": 0.15, "grano_tam": 3.0},
	"corteza_pino": {"se_inclina": 1.0, "textura": "corteza_pino", "rugosidad": 1.0, "especular": 0.0, "grano_fuerza": 0.15, "grano_tam": 3.0},
	"corteza_arce": {"se_inclina": 1.0, "textura": "corteza_arce", "rugosidad": 1.0, "especular": 0.0, "grano_fuerza": 0.1, "grano_tam": 2.0},
	"corteza_seca": {"se_inclina": 1.0, "textura": "corteza_seca", "rugosidad": 1.0, "especular": 0.0, "grano_fuerza": 0.15, "grano_tam": 2.0},
	"corteza_quemada": {"se_inclina": 1.0, "textura": "corteza_quemada", "rugosidad": 1.0, "especular": 0.05, "grano_fuerza": 0.15, "grano_tam": 2.0},
	"granito": {"textura": "granito", "rugosidad": 0.95, "especular": 0.05, "grano_fuerza": 0.15, "grano_tam": 3.0, "musgo": 0.25},
	"pinito": {"rugosidad": 1.0, "especular": 0.0, "grano_fuerza": 0.0},
	"corteza_musgo": {"textura": "corteza", "rugosidad": 1.0, "especular": 0.0, "musgo": 1.0, "grano_tam": 2.0},
	"madera": {"textura_tri": true, "tejido": "madera", "tejido_tam": 0.9, "tejido_fuerza": 0.7},
	"madera_rota": {"tejido": "madera", "tejido_tam": 0.5, "tejido_fuerza": 0.6},
	"pintura_auto": {"rugosidad": 0.32, "especular": 0.5, "grano_fuerza": 0.06, "grano_tam": 1.5},
	"caucho": {"rugosidad": 0.8},
	"esmalte": {"rugosidad": 0.35, "especular": 0.5, "grano_fuerza": 0.10, "grano_tam": 0.12},
	"metal": {"rugosidad": 0.35, "especular": 0.6, "grano_fuerza": 0.12, "grano_tam": 0.1},
	"luz_gas": {"emision": "#ffc870", "emision_fuerza": 5.0, "rugosidad": 0.98, "grano_fuerza": 0.0},
	"vidrio": {"emision": "#ffb65a", "emision_fuerza": 1.1, "rugosidad": 0.98, "grano_fuerza": 0.0},
	"brasa": {"emision": "#ff4a14", "emision_fuerza": 2.4, "emision_grano": 1.0, "rugosidad": 1.0},
	"faro": {"rugosidad": 0.2, "especular": 0.6},
	"lona": {"textura": "lona", "tinte": Color(1.5, 1.5, 1.5), "grano_fuerza": 0.12, "grano_tam": 1.2},
	"corte": {"textura": "corte", "rugosidad": 0.95, "grano_fuerza": 0.0},
	"tela_hamaca": {"tejido": "tejido", "tejido_tam": 0.06, "tejido_fuerza": 0.6},
	"almohada": {"tejido": "tejido", "tejido_tam": 0.02, "tejido_fuerza": 0.2, "grano_fuerza": 0.15},
	"plastico": {"rugosidad": 0.18, "especular": 0.6, "grano_fuerza": 0.2, "grano_tam": 0.8},
	"plastico_reloj": {"rugosidad": 0.4, "grano_fuerza": 0.05},
	"carton": {"textura": "carton", "grano_fuerza": 0.15},
	"cafe": {"rugosidad": 0.12, "especular": 0.7, "grano_fuerza": 0.0},
	"agujas": {"rugosidad": 1.0},
	"piedra": {"textura": "piedra", "rugosidad": 0.92, "grano_fuerza": 0.2, "grano_tam": 0.5, "musgo": 0.7},
	"tablas": {"textura": "tablas", "rugosidad": 0.95, "especular": 0.05, "grano_fuerza": 0.10, "grano_tam": 2.0},
	"tablas_verdes": {"textura": "tablas_verdes", "rugosidad": 0.95, "especular": 0.05, "grano_fuerza": 0.10, "grano_tam": 2.0},
	"tablas_crudas": {"textura": "tablas_crudas", "rugosidad": 0.95, "especular": 0.05, "grano_fuerza": 0.15, "grano_tam": 2.0},
	"troncos": {"textura": "troncos", "rugosidad": 0.95, "especular": 0.05, "grano_fuerza": 0.15, "grano_tam": 2.0},
	"tejas": {"textura": "tejas", "rugosidad": 0.8, "especular": 0.15, "grano_fuerza": 0.15, "grano_tam": 3.0},
	"chapa": {"textura": "chapa", "rugosidad": 0.5, "especular": 0.4, "grano_fuerza": 0.10},
	"chapa_pintada": {"textura": "chapa_pintada", "rugosidad": 0.5, "especular": 0.3, "grano_fuerza": 0.05},
	"cemento": {"textura": "cemento", "rugosidad": 0.9, "grano_fuerza": 0.10},
	"ladrillo": {"textura": "ladrillo", "rugosidad": 0.95, "grano_fuerza": 0.10},
	"ventana": {"textura": "ventana", "rugosidad": 0.25, "especular": 0.6, "grano_fuerza": 0.0},
	"vitrina": {"textura": "vitrina", "rugosidad": 0.2, "especular": 0.7, "grano_fuerza": 0.0},
	"puerta": {"textura": "puerta", "rugosidad": 0.8, "grano_fuerza": 0.0},
	"oscuro": {"tinte": "#141312", "rugosidad": 1.0, "especular": 0.0, "grano_fuerza": 0.0},
	"ventana_luz": {"textura": "ventana", "emision": "#ff9d42", "emision_fuerza": 3.2, "emision_mapa": 1.0, "rugosidad": 0.4, "grano_fuerza": 0.0},
	"ventana_tele": {"textura": "ventana", "emision": "#5f86b8", "emision_fuerza": 2.6, "emision_mapa": 1.0, "rugosidad": 0.4, "grano_fuerza": 0.0},
	"panel_luz": {"tinte": "#c9b68a", "emision": "#ffb85c", "emision_fuerza": 0.75, "rugosidad": 0.6, "grano_fuerza": 0.15, "grano_tam": 1.2},
	"foco_calle": {"emision": "#ff9a3c", "emision_fuerza": 4.0, "rugosidad": 0.9, "grano_fuerza": 0.0},
	"mimbre": {"rugosidad": 0.9, "grano_fuerza": 0.3, "grano_tam": 0.1},
}
const FOLLAJE := {
	"rama_abeto": {"textura": "rama_abeto", "mece": 0.045, "alto_mece": 12.0, "deja_pasar": 0.45},
	"rama_pino": {"textura": "rama_pino", "mece": 0.08, "alto_mece": 12.0, "deja_pasar": 0.5},
	"rama_arce": {"textura": "rama_arce", "mece": 0.05, "alto_mece": 4.0, "deja_pasar": 1.0},
	"rama_seca": {"textura": "rama_seca", "mece": 0.01, "alto_mece": 8.0, "deja_pasar": 0.0, "corte": 0.35},
	"arandano": {"textura": "arandano", "mece": 0.03, "alto_mece": 0.8, "deja_pasar": 0.7},
	"helecho": {"textura": "helecho", "mece": 0.035, "alto_mece": 0.5, "deja_pasar": 0.8},
	"hojas": {"textura": "hojas", "mece": 0.0, "deja_pasar": 0.4},
	"hojarasca": {"textura": "hojarasca", "mece": 0.0, "deja_pasar": 0.0},
	"pasto": {"textura": "pasto", "mece": 0.05, "alto_mece": 0.4, "deja_pasar": 0.7},
	"pasto_seco": {"textura": "pasto_seco", "mece": 0.05, "alto_mece": 0.4, "deja_pasar": 0.7},
	"junco": {"textura": "junco", "mece": 0.07, "alto_mece": 0.9, "deja_pasar": 0.7},
}
static var _cache := {}


static func tex(nombre: String) -> Texture2D:
	return load(T + nombre + ".png")


static func crear(nombre: String, extra := {}) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	var d: Dictionary
	if FOLLAJE.has(nombre):
		m.shader = load("res://materiales/follaje.gdshader")
		d = FOLLAJE[nombre]
	else:
		m.shader = load("res://materiales/solido.gdshader")
		m.set_shader_parameter("grano", tex("grano"))
		m.set_shader_parameter("musgo_tex", tex("musgo"))
		d = TABLA.get(nombre, {})
	for k in d:
		_poner(m, k, d[k])
	for k in extra:
		_poner(m, k, extra[k])
	return m


static func _poner(m: ShaderMaterial, k: String, val: Variant) -> void:
	if k in ["textura", "patron", "tejido"] and val is String:
		m.set_shader_parameter(k, tex(val))
	elif k in ["tinte", "emision", "franja_color"] and val is String:
		m.set_shader_parameter(k, Color(val))
	else:
		m.set_shader_parameter(k, val)


static func de(original: Material) -> Material:
	if original == null:
		return crear("piedra")
	var n := original.resource_name
	if n.length() > 4 and n.right(3).is_valid_int() and n[-4] in "._":      # Blender numera los repetidos: «h_piel.001»
		n = n.left(-4)
	if n == "hongo_piel":
		return Contorno.material_comun()
	if n.begins_with("hongo"):
		return Contorno.material_hongo()
	if n.begins_with("h_"):      # pocos triángulos y todo pintado en su propia textura (herramientas/blender/hornear.py)
		var t := (original as BaseMaterial3D).albedo_texture
		var k := "%s %d" % [n, t.get_rid().get_id()]
		if not _cache.has(k):
			_cache[k] = crear(n.substr(2), {"textura": t, "franja": 0.0, "grano_fuerza": 0.0})
		return _cache[k]
	if _cache.has(n):
		return _cache[n]
	var m: ShaderMaterial
	if n.begins_with("cara_"):
		m = crear("piel", {"textura": (original as BaseMaterial3D).albedo_texture, "grano_fuerza": 0.0, "rugosidad": 0.70})
	else:
		m = crear(n)
	_cache[n] = m
	return m


## Recorre un modelo importado y le pone los materiales del juego.
static func vestir(nodo: Node) -> Node:
	for hijo in nodo.find_children("*", "MeshInstance3D", true, false):
		var mi := hijo as MeshInstance3D
		for i in mi.mesh.get_surface_count():
			mi.set_surface_override_material(i, de(mi.mesh.surface_get_material(i)))
	return nodo


static func modelo(nombre: String) -> Node3D:
	var n: Node3D = (load("res://modelos/%s.glb" % nombre) as PackedScene).instantiate()
	return vestir(n) as Node3D


## Un solo nodo de un .glb con varios objetos (cocina, hongos, plantas, telas).
static func pieza(archivo: String, nombre: String) -> Node3D:
	var t: Node = (load("res://modelos/%s.glb" % archivo) as PackedScene).instantiate()
	var n: Node3D = t.find_child(nombre, true, false)
	n.owner = null
	n.get_parent().remove_child(n)
	t.free()
	n.position = Vector3.ZERO
	if n is MeshInstance3D:
		for i in n.mesh.get_surface_count():
			n.set_surface_override_material(i, de(n.mesh.surface_get_material(i)))
	return vestir(n) as Node3D


static func malla(archivo: String, nombre: String) -> Mesh:
	var t: Node = (load("res://modelos/%s.glb" % archivo) as PackedScene).instantiate()
	var m: Mesh = (t.find_child(nombre, true, false) as MeshInstance3D).mesh
	t.free()
	return m
