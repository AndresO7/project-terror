class_name Carretera
extends Node3D
## La orilla de la carretera frente al puesto: tienda cerrada, cabaña con luz, casa rodante,
## letreros, postes y los otros puestos a lo lejos. Fondo: nada de aquí se usa ni explica nada.
## Los modelos miran a +z; por eso lo del otro lado de la carretera va girado media vuelta.

const LETRA := "res://fuentes/Overpass_700Bold.woff2"
const PINCEL := "res://fuentes/CaveatBrush_400Regular.ttf"
var mundo: Mundo
var _tele: Array[ShaderMaterial] = []
var _luz_tele: OmniLight3D
var _panel: Array[ShaderMaterial] = []
var _luz_panel: OmniLight3D
var _faros: Array[OmniLight3D] = []
var _postes: Array[Node3D] = []
var farola: SpotLight3D              ## la única que funciona
var _de_noche: Array[Light3D] = []
var telefono: Node3D             ## el de la hora: se usa en las escenas 4, 10 y 11
var _segundero: Node3D


func armar(m: Mundo) -> void:
	mundo = m
	var t := _poner("tienda", -9.0, 23.4, PI, 5.2)
	_letras(t, "texto", "ABARROTES", LETRA, 0.52, Color(0.36, 0.12, 0.08))
	_letras(t, "texto_hielo", "HIELO", LETRA, 0.30, Color(0.22, 0.30, 0.40))
	_letras(t, "texto_cerrado", "CERRADO", PINCEL, 0.17, Color(0.55, 0.47, 0.34))
	_foco(t, "lampara", Color(1.0, 0.66, 0.34), 2.4, 7.5)
	_omni(t, Vector3(0, 4.3, 1.3), Color(1.0, 0.72, 0.42), 1.3, 4.5)
	# el reloj de la tienda, parado a las cuatro: el segundero lo intenta y no avanza
	var r_ := Materiales.modelo("reloj_pared")
	t.add_child(r_)
	r_.position = Vector3(0.86, 1.92, 0.02)
	r_.find_child("hora", true, false).rotation.z = -TAU * 4.0 / 12.0
	_segundero = r_.find_child("segundo", true, false)
	telefono = _poner("telefono", -5.9, 20.35, PI + 0.12, 0.34)
	_letras(telefono, "texto", "TELÉFONO", LETRA, 0.055, Color(0.20, 0.10, 0.08))
	_foco(telefono, "lampara", Color(1.0, 0.78, 0.50), 1.1, 2.6)
	_poner("surtidor", -12.4, 20.0, PI + 0.05, 1.0)
	var l := _poner("letrero_alto", -3.3, 20.3, PI - 0.55, 0.7)
	_letras(l, "texto", "GASOLINA\nHIELO · CAFÉ", LETRA, 0.345, Color(0.17, 0.08, 0.06))
	_letras(l, "texto_2", "LUNES NO", LETRA, 0.24, Color(0.17, 0.08, 0.06))
	_panel = _mios(l, "panel_luz")
	_luz_panel = _omni(l, Vector3(0, 4.6, 0.9), Color(1.0, 0.70, 0.36), 1.9, 9.0)
	var c := _poner("cabana", 15.5, 24.8, PI + 0.16, 4.0)
	_foco(c, "lampara", Color(1.0, 0.62, 0.30), 1.6, 6.5)
	_poner("cobertizo", 22.5, 22.8, PI - 0.3, 2.0)
	var r := _poner("casa_rodante", -17.6, 8.4, PI * 0.5 - 0.35, 2.4)
	_tele = _mios(r, "ventana_tele")
	_luz_tele = _omni(r, Vector3(-1.5, 1.7, 1.9), Color(0.45, 0.62, 0.95), 0.9, 4.0)
	var v := _poner("letrero_carretera", -8.6, 12.2, 0.95, 0.4)
	_letras(v, "texto", "Lago            1\nPueblo      19", LETRA, 0.25, Color(0.60, 0.56, 0.45))
	var w := _poner("letrero_madera", 4.0, 11.9, 0.35, 0.3)
	_letras(w, "texto", "CAMPAMENTO\nDESPACIO", PINCEL, 0.235, Color(0.12, 0.08, 0.06))
	for p in [[-24.0, 0.0], [-4.6, 0.02], [14.0, -0.03], [32.0, 0.05]]:
		var q := _al_lado(p[0], 4.3)
		_postes.append(_poner("poste_luz", q.x, q.z, PI + q.y + p[1], 0.3))
	# solo funciona una de las lámparas
	farola = SpotLight3D.new()
	farola.light_color = Color(1.0, 0.60, 0.26)
	farola.light_energy = 26.0
	farola.spot_range = 12.0
	farola.spot_angle = 58.0
	farola.spot_attenuation = 0.9
	farola.spot_angle_attenuation = 0.7
	farola.shadow_enabled = true
	farola.shadow_bias = 0.06
	_postes[1].find_child("lampara", true, false).add_child(farola)
	farola.rotation.x = -PI / 2
	_de_noche.append(farola)
	for i in [0, 2, 3]:
		for mt in _mios(_postes[i], "foco_calle"):
			mt.set_shader_parameter("emision_fuerza", 0.0)
	_cables()
	for x in [14.0, 18.0, 22.0, 26.0, 30.0, -20.0, -24.0, -28.0]:
		var q := _al_lado(x, -3.25)
		_poner("guardarrail", q.x, q.z, q.y, 0.0)
	_suelto("buzon", 11.4, 19.0, PI - 0.1)
	_suelto("bidon", -14.4, 22.4, 0.4)
	_suelto("neumaticos", -14.3, 23.4, 1.2)
	_suelto("bidon", -15.0, 22.9, 2.0)
	_suelto("hielera", -15.3, 9.6, 0.5)
	# los otros puestos: el relato cuenta cinco o seis
	for p in [[-26.0, 0.3], [21.0, -0.2], [30.0, 0.15]]:
		var q := _al_lado(p[0], -4.7)
		var m_ := _poner("puesto", q.x, q.z, PI + q.y + p[1], 0.9)
		var g := Materiales.modelo("lampara_gas")
		m_.add_child(g)
		g.position = Vector3(0.35, 0.816, 0)
		_faros.append(_omni(g, Vector3(0, 0.5, 0), Color(1.0, 0.72, 0.40), 2.2, 5.5))


## Punto a `lado` metros del eje (positivo: enfrente del puesto). Devuelve x, giro, z.
func _al_lado(x: float, lado: float) -> Vector3:
	var l: PackedVector2Array = mundo.carretera.linea
	for i in l.size() - 1:
		if l[i].x <= x and l[i + 1].x >= x:
			var d := (l[i + 1] - l[i]).normalized()
			var p := l[i].lerp(l[i + 1], (x - l[i].x) / (l[i + 1].x - l[i].x)) + Vector2(-d.y, d.x) * lado
			return Vector3(p.x, -atan2(d.y, d.x), p.y)
	return Vector3(x, 0, 15.0 + lado)


func _poner(nombre: String, x: float, z: float, giro: float, radio: float) -> Node3D:
	var n := Materiales.modelo(nombre)
	add_child(n)
	n.position = Vector3(x, mundo.altura(x, z), z)
	n.rotation.y = giro
	if radio > 0.05:
		var f := Vector2(x, z)
		if radio > 2.0:       # las casas crecen hacia atrás de la fachada
			f -= Vector2(sin(giro), cos(giro)) * radio * 0.6
		mundo.obstaculos.append(Vector3(f.x, f.y, radio))
	return n


func _suelto(nombre: String, x: float, z: float, giro: float) -> void:
	var n := Materiales.pieza("menudos", nombre)
	add_child(n)
	n.position = Vector3(x, mundo.altura(x, z), z)
	n.rotation.y = giro


func _letras(n: Node3D, hueco: String, t: String, fuente: String, alto: float, color: Color) -> void:
	var e: Node3D = n.find_child(hueco, true, false)
	var l := Label3D.new()
	l.font = load(fuente)
	l.font_size = 96
	l.pixel_size = alto / 96.0
	l.modulate = color
	l.outline_size = 0
	l.shaded = true
	l.double_sided = false
	l.alpha_cut = Label3D.ALPHA_CUT_DISCARD
	l.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	l.line_spacing = -14
	l.text = t
	e.add_child(l)


## Copia propia de un material, para poder hacerlo parpadear sin tocar a los demás.
func _mios(n: Node3D, nombre: String) -> Array[ShaderMaterial]:
	var r: Array[ShaderMaterial] = []
	for h in n.find_children("*", "MeshInstance3D", true, false):
		var mi := h as MeshInstance3D
		for i in mi.mesh.get_surface_count():
			var o := mi.mesh.surface_get_material(i)
			if o and o.resource_name == nombre:
				var m := Materiales.crear(nombre)
				mi.set_surface_override_material(i, m)
				r.append(m)
	return r


func _foco(n: Node3D, hueco: String, color: Color, fuerza: float, alcance: float) -> void:
	_omni(n.find_child(hueco, true, false), Vector3.ZERO, color, fuerza, alcance)


func _omni(n: Node3D, p: Vector3, color: Color, fuerza: float, alcance: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = color
	l.light_energy = fuerza
	l.omni_range = alcance
	l.omni_attenuation = 1.3
	n.add_child(l)
	l.position = p
	_de_noche.append(l)
	return l


func _cables() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in _postes.size() - 1:
		for k in 3:
			var a: Vector3 = _postes[i].find_child("cable_%d" % (k + 1), true, false).global_position
			var b: Vector3 = _postes[i + 1].find_child("cable_%d" % (k + 1), true, false).global_position
			var ant := a
			for s in range(1, 11):
				var t := s / 10.0
				var p := a.lerp(b, t) - Vector3(0, (0.75 + 0.12 * k) * 4.0 * t * (1.0 - t), 0)
				for g in [Vector3(0, 0.013, 0), Vector3(0, 0, 0.013)]:
					for q in [ant - g, ant + g, p + g, ant - g, p + g, p - g]:
						st.add_vertex(q - global_position)
				ant = p
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = Color(0.03, 0.03, 0.035)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


## El pie de la lámpara que funciona, y cómo se apaga y se prende.
func bajo_la_farola() -> Vector3:
	return _postes[1].find_child("lampara", true, false).global_position


func farola_prendida(si: bool) -> void:
	farola.light_energy = 26.0 if si else 0.0
	for mt in _mios(_postes[1], "foco_calle"):
		mt.set_shader_parameter("emision_fuerza", 4.0 if si else 0.0)


## De día las lámparas están apagadas.
func encender(noche: float) -> void:
	for l in _de_noche:
		l.visible = noche > 0.05


func _process(_dt: float) -> void:
	var t := Time.get_ticks_msec() * 0.001
	# el televisor cambia de plano; el letrero tiene un tubo por morirse
	var tv := 0.55 + 0.45 * absf(sin(floor(t * 2.3) * 12.9898)) + 0.06 * sin(t * 31.0)
	for m in _tele:
		m.set_shader_parameter("emision_fuerza", 2.4 * tv)
	_luz_tele.light_energy = 0.9 * tv
	_segundero.rotation.z = TAU / 60.0 * (1.0 + 0.9 * exp(-9.0 * fmod(t, 1.0)))
	var falla := 0.35 if fmod(t, 9.7) < 0.09 or (fmod(t, 9.7) > 0.22 and fmod(t, 9.7) < 0.30) else 1.0
	for m in _panel:
		m.set_shader_parameter("emision_fuerza", 0.75 * falla)
	_luz_panel.light_energy = 1.9 * falla
