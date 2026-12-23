class_name Interfaz
extends CanvasLayer
## Subtítulos, opciones, avisos de interacción, fundidos, títulos y menús.
## Nada es blanco puro: el papel es crema. La caja vive abajo y no tapa lo que hay que mirar.

signal nunca
signal elegido(i: int)
signal avanzar

const CREMA := Color(0.80, 0.745, 0.62)
const OCRE := Color(0.78, 0.55, 0.24)
const TINTA := Color(0.035, 0.03, 0.035)

var letra: Font
var letra_i: Font
var letra_n: Font
var velo: ColorRect
var centro: Label
var sub_centro: Label
var quien: Label
var linea: Label
var _franja: PanelContainer
var caja_op: VBoxContainer
var aviso: Label
var _fila: HBoxContainer
var _tecla: PanelContainer
var _mando := false            ## lo último que se tocó fue un mando
var punto: Control
var menu: Control
var opciones_activas: Array = []
var sel := 0
var piloto := false          ## el autopiloto elige solo
var piloto_elige := 0
var hablando := false
var opciones_abajo := true
var _pide_avanzar := false
var _punto_a := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 10
	letra = load("res://fuentes/Alegreya_500Medium.ttf")
	letra_i = load("res://fuentes/Alegreya_500Medium_Italic.ttf")
	letra_n = load("res://fuentes/Alegreya_700Bold.ttf")
	velo = ColorRect.new()
	velo.color = Color(0, 0, 0, 1)
	velo.set_anchors_preset(Control.PRESET_FULL_RECT)
	velo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(velo)
	punto = Control.new()
	punto.set_anchors_preset(Control.PRESET_CENTER)
	punto.draw.connect(func():
		punto.draw_circle(Vector2.ZERO, 3.2, Color(TINTA, 0.55 * _punto_a))
		punto.draw_circle(Vector2.ZERO, 2.0, Color(CREMA, 0.8 * _punto_a))
		if _abre > 0.01:         # con algo que usar delante, el punto se abre en un aro
			punto.draw_arc(Vector2.ZERO, 5.0 + 7.0 * _abre, 0.0, TAU, 28, Color(TINTA, 0.5 * _abre * _punto_a), 4.0, true)
			punto.draw_arc(Vector2.ZERO, 5.0 + 7.0 * _abre, 0.0, TAU, 28, Color(CREMA, 0.85 * _abre * _punto_a), 1.8, true))
	add_child(punto)
	letra_v = load("res://fuentes/VT323_400Regular.ttf")
	osd = Control.new()
	osd.set_anchors_preset(Control.PRESET_FULL_RECT)
	osd.mouse_filter = Control.MOUSE_FILTER_IGNORE
	osd.visible = false
	osd.draw.connect(_pintar_osd)
	add_child(osd)
	move_child(osd, 0)
	var abajo := VBoxContainer.new()
	abajo.set_anchors_preset(Control.PRESET_FULL_RECT)
	abajo.offset_bottom = -54
	abajo.alignment = BoxContainer.ALIGNMENT_END
	abajo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	abajo.add_theme_constant_override("separation", 2)
	add_child(abajo)
	_franja = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(TINTA, 0.62)
	sb.set_corner_radius_all(5)
	sb.content_margin_left = 26
	sb.content_margin_right = 26
	sb.content_margin_top = 4
	sb.content_margin_bottom = 8
	_franja.add_theme_stylebox_override("panel", sb)
	_franja.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_franja.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_franja.visible = false
	abajo.add_child(_franja)
	var pila := VBoxContainer.new()
	pila.add_theme_constant_override("separation", -4)
	pila.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_franja.add_child(pila)
	quien = _etiqueta(pila, letra_n, 25, OCRE)
	linea = _etiqueta(pila, letra, 38, CREMA)
	caja_op = VBoxContainer.new()
	caja_op.add_theme_constant_override("separation", 0)
	caja_op.mouse_filter = Control.MOUSE_FILTER_IGNORE
	abajo.add_child(caja_op)
	_fila = HBoxContainer.new()
	_fila.alignment = BoxContainer.ALIGNMENT_CENTER
	_fila.add_theme_constant_override("separation", 12)
	_fila.mouse_filter = Control.MOUSE_FILTER_IGNORE
	abajo.add_child(_fila)
	_tecla = _hacer_tecla(_fila, "E", 24)
	aviso = _etiqueta(_fila, letra_i, 29, CREMA.darkened(0.08))
	_poner_aviso()
	centro = _etiqueta(self, letra, 46, CREMA)
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	centro.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	sub_centro = _etiqueta(self, letra_i, 32, CREMA.darkened(0.15))
	sub_centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sub_centro.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	sub_centro.offset_top = 170
	Opciones.cambio.connect(_tamanos)
	_tamanos()


func _tamanos() -> void:
	var k: float = Opciones.subtitulos
	quien.add_theme_font_size_override("font_size", int(25 * k))
	linea.add_theme_font_size_override("font_size", int(38 * k))
	aviso.add_theme_font_size_override("font_size", int(29 * k))


func _etiqueta(padre: Node, f: Font, tam: int, color: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_override("font", f)
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(TINTA, 0.9))
	l.add_theme_constant_override("outline_size", 9)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	padre.add_child(l)
	return l


# ------------------------------------------------------------ el visor de la cámara de video
var letra_v: Font
var osd: Control
var fecha_video := "OCT 11 1993"
var reproduce := false         ## 1: es la cinta, no lo que se está viendo
var hora_video := -1.0         ## la hora que se escribe; -1, la del reloj
var _v := {"t": 0.0, "n": false, "pila": 1.0, "pilas": 0, "acerca": 0.0}

func video(t: float, noche: bool, pila: float, pilas: int, acerca: float) -> void:
	_v = {"t": t, "n": noche, "pila": pila, "pilas": pilas, "acerca": acerca}
	osd.visible = t > 0.5
	if osd.visible:
		osd.queue_redraw()


func _pintar_osd() -> void:
	var w := osd.size.x
	var h := osd.size.y
	var m := h * 0.075
	var c := Color(0.62, 0.80, 0.60, 0.85) if _v.n else Color(CREMA, 0.85)
	var t := Time.get_ticks_msec()
	var pon := func(pos: Vector2, texto: String, tam: int, col: Color, der := false) -> void:
		var x := pos.x - (letra_v.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x if der else 0.0)
		osd.draw_string(letra_v, Vector2(x + 3, pos.y + 3), texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, Color(0, 0, 0, 0.5))
		osd.draw_string(letra_v, Vector2(x, pos.y), texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, col)
	# las esquinas del encuadre
	for e in [Vector2(m, m), Vector2(w - m, m), Vector2(m, h - m), Vector2(w - m, h - m)]:
		var s := Vector2(signf(w * 0.5 - e.x), signf(h * 0.5 - e.y))
		osd.draw_line(e, e + Vector2(s.x * 46, 0), Color(c, 0.5), 3.0)
		osd.draw_line(e, e + Vector2(0, s.y * 34), Color(c, 0.5), 3.0)
	if reproduce:
		pon.call(Vector2(m + 26, m + 66), "PLAY", 60, c)
		var a := Vector2(m + 142, m + 50)
		osd.draw_colored_polygon(PackedVector2Array([a + Vector2(0, -16), a + Vector2(26, 0), a + Vector2(0, 16)]), c)
	else:
		if t % 1000 < 620:
			osd.draw_circle(Vector2(m + 40, m + 48), 13.0, Color(0.72, 0.13, 0.09, 0.9))
		pon.call(Vector2(m + 66, m + 66), "REC", 60, c)
	var s_ := int(Reloj.hora if hora_video < 0.0 else hora_video)
	pon.call(Vector2(m + 26, h - m - 74), "%s %d:%02d:%02d" % ["AM" if s_ % 86400 < 43200 else "PM", (s_ / 3600 + 11) % 12 + 1, s_ / 60 % 60, s_ % 60], 60, c)
	pon.call(Vector2(m + 26, h - m - 24), fecha_video, 60, c)
	if reproduce:
		return
	# la pila y las de repuesto
	var b := Vector2(w - m - 126, m + 28)
	var baja: bool = _v.pila < 0.18
	if not baja or t % 700 < 420:
		var cb := Color(0.75, 0.20, 0.12, 0.9) if baja else c
		osd.draw_rect(Rect2(b, Vector2(88, 38)), cb, false, 3.0)
		osd.draw_rect(Rect2(b + Vector2(88, 11), Vector2(8, 16)), cb)
		for i in 4:
			if _v.pila > i * 0.25:
				osd.draw_rect(Rect2(b + Vector2(7 + i * 19.5, 7), Vector2(16, 24)), cb)
	pon.call(Vector2(b.x - 16, m + 66), "+%d" % _v.pilas, 52, c, true)
	if _v.n:
		pon.call(Vector2(w - m - 26, h - m - 24), "VISOR", 60, c, true)
	if _v.acerca > 0.01:
		var z := Vector2(w * 0.5 - 130, h - m - 40)
		osd.draw_rect(Rect2(z, Vector2(260, 14)), c, false, 2.0)
		osd.draw_rect(Rect2(z + Vector2(2 + 236 * float(_v.acerca), 2), Vector2(20, 10)), c)


var _abre := 0.0

func _process(dt: float) -> void:
	_abre = move_toward(_abre, 1.0 if _uso != "" else 0.0, dt * 6.0)
	osd.modulate.a = 1.0 - velo.color.a
	punto.modulate.a = 1.0 - smoothstep(0.3, 0.9, velo.color.a)      # sobre el negro no hay mirilla
	punto.queue_redraw()


## Una tecla dibujada, para que se lea de un vistazo cuál hay que apretar.
func _hacer_tecla(padre: Node, t: String, tam: int) -> PanelContainer:
	var c := PanelContainer.new()
	var s := StyleBoxFlat.new()
	s.bg_color = Color(CREMA.darkened(0.10), 0.95)
	s.border_color = CREMA.darkened(0.55)
	s.set_border_width_all(1)
	s.border_width_bottom = 4
	s.set_corner_radius_all(5)
	s.content_margin_left = 11
	s.content_margin_right = 11
	s.content_margin_top = 0
	s.content_margin_bottom = 1
	c.add_theme_stylebox_override("panel", s)
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	padre.add_child(c)
	var l := _etiqueta(c, letra_n, tam, TINTA)
	l.add_theme_constant_override("outline_size", 0)
	l.text = t
	return c


const TECLAS := {"interactuar": ["E", "A"], "linterna": ["F", "Y"], "reloj": ["Q", "X"], "apurar": ["Mayús", "L3"], "agacharse": ["C", "B"], "arrastrar": ["Clic", "RT"], "camara": ["Clic derecho", "LT"], "respirar": ["Espacio", "LB"], "acercar": ["Rueda", "Cruceta"], "caminar": ["WASD", "Palanca"]}

func nombre_tecla(accion: String) -> String:
	return TECLAS[accion][1 if _mando else 0]


func _input(e: InputEvent) -> void:
	var m := _mando
	if e is InputEventJoypadButton or (e is InputEventJoypadMotion and absf(e.axis_value) > 0.4):
		_mando = true
	elif e is InputEventKey or e is InputEventMouseButton:
		_mando = false
	if m != _mando:
		_poner_aviso()


# ------------------------------------------------------------ diálogo
## Muestra una línea de datos/dialogos.json y espera a que se lea (o a que el jugador avance).
func decir(clave: String, minimo := 0.0) -> void:
	var l := Textos.linea(clave)
	await decir_texto(l[0], l[1], minimo)


func decir_texto(nombre: String, texto: String, minimo := 0.0) -> void:
	hablando = true
	poner_linea(nombre, texto)
	quien.visible = nombre != ""
	var dur := maxf(minimo, 1.5 + texto.length() * 0.058)
	var t := 0.0
	_pide_avanzar = false
	while t < dur:
		await (Engine.get_main_loop() as SceneTree).process_frame
		if not is_inside_tree():
			await nunca       # se volvió al menú: esta línea ya no la espera nadie
		if not get_tree().paused:
			t += get_process_delta_time()
		if _pide_avanzar and t > 0.45:
			break
	poner_linea("", "")
	hablando = false


## Texto corto sin nombre: olores.
func nota(texto: String, dur := 3.0) -> void:
	await decir_texto("", texto, dur)


## Hasta tres opciones. Devuelve el índice elegido.
func elegir(clave: String) -> int:
	return await elegir_de(Textos.opciones(clave))


func elegir_de(lista: Array, corchetes := true) -> int:
	mostrar_opciones(lista, corchetes)
	var i: int = await elegido
	ocultar_opciones()
	return i


func mostrar_opciones(lista: Array, corchetes := true) -> void:
	opciones_activas = lista
	sel = 0
	for h in caja_op.get_children():
		h.queue_free()
	for i in lista.size():
		var l := _etiqueta(caja_op, letra, int(35 * Opciones.subtitulos), CREMA)
		l.text = ("[%s]" if corchetes else "%s") % lista[i]
		l.set_meta("i", i)
	_marcar()


func ocultar_opciones() -> void:
	opciones_activas = []
	for h in caja_op.get_children():
		h.queue_free()


func _marcar() -> void:
	for h in caja_op.get_children():
		if h.is_queued_for_deletion():
			continue
		var s: bool = h.get_meta("i") == sel
		h.add_theme_color_override("font_color", OCRE.lightened(0.15) if s and opciones_activas.size() > 1 else CREMA if s else CREMA.darkened(0.38))


func elegir_ya(i: int) -> void:
	if i < opciones_activas.size():
		Sonido.efecto("clic", 0.25)
		elegido.emit(i)


func _unhandled_input(e: InputEvent) -> void:
	if get_tree().paused:
		return
	if not opciones_activas.is_empty():
		var n := opciones_activas.size()
		if e is InputEventKey and e.pressed and not e.echo and e.physical_keycode in [KEY_1, KEY_2, KEY_3]:
			elegir_ya(e.physical_keycode - KEY_1)
		elif e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			sel = posmod(sel + (1 if e.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1), n)
			_marcar()
		elif e.is_action_pressed("ui_down") or e.is_action_pressed("ui_up"):
			sel = posmod(sel + (1 if e.is_action_pressed("ui_down") else -1), n)
			_marcar()
		elif e.is_action_pressed("interactuar") or e.is_action_pressed("ui_accept"):
			elegir_ya(sel)
		else:
			return
		get_viewport().set_input_as_handled()
	elif hablando and (e.is_action_pressed("interactuar") or e.is_action_pressed("arrastrar") or e.is_action_pressed("ui_accept")):
		_pide_avanzar = true
		avanzar.emit()


var _pista := ""
var _uso := ""

## Pista de la escena (qué se puede hacer con las manos).
func avisar(t: String) -> void:
	_pista = t
	_poner_aviso()


## Lo que se puede usar ahora mismo con E. Tapa a la pista mientras dura.
func usar_texto(t: String) -> void:
	_uso = t
	_poner_aviso()


func _poner_aviso() -> void:
	if aviso == null:
		return
	var t := _uso if _uso != "" else _pista
	var k := nombre_tecla("interactuar") if _uso != "" else ""
	if _uso == "" and " para " in t:           # «F para la linterna»: la primera palabra es la tecla
		var i := t.find(" para ")
		for a in TECLAS:
			if TECLAS[a][0] == t.left(i):
				k = nombre_tecla(a)
				t = t.substr(i + 1)
	_tecla.visible = k != ""
	(_tecla.get_child(0) as Label).text = k
	_fila.visible = t != ""
	if aviso.text != t:
		aviso.text = t


## Subtítulo sobre una franja oscura del ancho del texto.
func poner_linea(nombre: String, texto: String) -> void:
	quien.text = nombre
	linea.text = texto
	var tam: int = linea.get_theme_font_size("font_size")
	var ancho := letra.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
	var largo := ancho > 1180.0
	linea.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if largo else TextServer.AUTOWRAP_OFF
	linea.custom_minimum_size.x = 1180.0 if largo else 0.0
	linea.reset_size()
	_franja.visible = texto != ""


func mirilla(visible_: bool) -> void:
	_punto_a = 1.0 if visible_ else 0.0


# ------------------------------------------------------------ fundidos y títulos
func fundir(a: float, dur := 1.0) -> void:
	if dur <= 0.0:
		velo.color.a = a
		return
	var tw := create_tween().set_process_mode(Tween.TWEEN_PROCESS_IDLE)
	tw.tween_property(velo, "color:a", a, dur)
	await tw.finished


func titulo(t: String, dur := 3.0, entra := 1.0, sale := 1.0) -> void:
	centro.text = t
	centro.modulate.a = 0
	var tw := create_tween()
	tw.tween_property(centro, "modulate:a", 1.0, entra)
	tw.tween_interval(dur)
	if sale > 0.0:
		tw.tween_property(centro, "modulate:a", 0.0, sale)
	await tw.finished
	if sale > 0.0:
		centro.text = ""


## Entre noche y noche: el número y su nombre, sobre negro.
func tarjeta(arriba: String, abajo: String, dur := 1.5) -> void:
	centro.add_theme_font_size_override("font_size", 50)
	centro.text = arriba
	sub_centro.text = abajo
	sub_centro.offset_top = 104
	centro.modulate.a = 0.0
	sub_centro.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(centro, "modulate:a", 1.0, 0.5)
	tw.parallel().tween_property(sub_centro, "modulate:a", 1.0, 0.7)
	tw.tween_interval(dur)
	tw.tween_property(centro, "modulate:a", 0.0, 0.5)
	tw.parallel().tween_property(sub_centro, "modulate:a", 0.0, 0.5)
	await tw.finished
	limpiar_centro()


func limpiar_centro() -> void:
	centro.text = ""
	sub_centro.text = ""
	centro.modulate.a = 1.0
	sub_centro.modulate.a = 1.0
	sub_centro.offset_top = 170
	centro.add_theme_font_size_override("font_size", 46)


# ------------------------------------------------------------ menús
## El único blanco de los menús, como en el juego: un hongo que brota junto a lo que está elegido.
class Brote extends Control:
	var t := 0.0
	var meta := 0.0
	func _process(dt: float) -> void:
		if t != meta:
			t = move_toward(t, meta, dt * 4.5)
			queue_redraw()
	func _draw() -> void:
		if t <= 0.0:
			return
		var s := t * (1.0 + 0.35 * sin(t * PI))
		var y := 17.0
		draw_line(Vector2(0, y), Vector2(1.0, y - 21.0 * s), Color(0.86, 0.84, 0.80), 6.0 * s)
		var c := PackedVector2Array()
		for i in 15:
			var a := PI * i / 14.0
			c.append(Vector2(1.0 + cos(a) * 14.0 * s, y - 19.0 * s - sin(a) * 12.0 * s))
		draw_colored_polygon(c, Color.WHITE)
		draw_line(Vector2(1.0 - 12.0 * s, y - 18.0 * s), Vector2(1.0 + 12.0 * s, y - 18.0 * s), Color(0.70, 0.67, 0.63), 2.0)


func boton(padre: Node, txt: String, fn: Callable, tam := 42) -> Button:
	var b := Button.new()
	b.text = txt
	b.flat = true
	b.add_theme_font_override("font", letra)
	b.add_theme_font_size_override("font_size", tam)
	for c in ["font_color", "font_pressed_color"]:
		b.add_theme_color_override(c, CREMA)
	for c in ["font_hover_color", "font_focus_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(c, OCRE.lightened(0.2))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.pressed.connect(func():
		Sonido.efecto("clic", 0.3)
		fn.call())
	var br := Brote.new()
	b.add_child(br)
	br.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	br.position = Vector2(-26, 0)
	b.focus_entered.connect(func(): br.meta = 1.0)
	b.focus_exited.connect(func(): br.meta = 0.0)
	b.mouse_entered.connect(func():
		if not b.disabled:
			b.grab_focus())
	padre.add_child(b)
	return b


func quitar_menu() -> void:
	if menu:
		menu.queue_free()
		menu = null


func _marco(x := 190.0) -> VBoxContainer:
	quitar_menu()
	menu = Control.new()
	menu.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(menu)
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.offset_left = x
	v.offset_right = -x
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 6)
	menu.add_child(v)
	return v


## jugar recibe la escena desde la que se empieza.
func menu_principal(jugar: Callable) -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var v := _marco()
	var t := _etiqueta(v, letra, 84, CREMA)
	t.text = Textos.d.titulo
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_hueco(v, 46)
	var b: Button
	if Partida.escena > 1:
		b = boton(v, "%s · %s" % [Textos.ui("continuar"), Textos.d.noches[Partida.noche_de(Partida.escena)][0].to_lower()], jugar.bind(Partida.escena))
		boton(v, Textos.ui("de_nuevo"), jugar.bind(1))
	else:
		b = boton(v, Textos.ui("jugar"), jugar.bind(1))
	if Partida.llegado > 1:
		boton(v, Textos.ui("noches"), func(): menu_noches(jugar))
	boton(v, Textos.ui("opciones"), func(): menu_opciones(func(): menu_principal(jugar)))
	boton(v, Textos.ui("salir"), func(): get_tree().quit())
	_hueco(v, 60)
	var a := _etiqueta(v, letra_i, 27, CREMA.darkened(0.25))
	a.text = Textos.d.aviso
	a.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.grab_focus()


## Las noches a las que ya se llegó.
func menu_noches(jugar: Callable) -> void:
	var v := _marco()
	_sombra(0.80)
	v.add_theme_constant_override("separation", 0)
	var hasta: int = Partida.noche_de(Partida.llegado)
	var primero: Button = null
	for i in Textos.d.noches.size():
		var n: Array = Textos.d.noches[i]
		if i <= hasta:
			var b := boton(v, "%s. %s" % n, jugar.bind(Partida.NOCHES[i]), 36)
			if primero == null:
				primero = b
		else:
			var l := _etiqueta(v, letra, 36, CREMA.darkened(0.60))
			l.text = "%s." % n[0]
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_hueco(v, 26)
	boton(v, Textos.ui("volver"), func(): menu_principal(jugar))
	primero.grab_focus()


func _sombra(a: float) -> void:
	var f := ColorRect.new()
	f.color = Color(TINTA, a)
	f.set_anchors_preset(Control.PRESET_FULL_RECT)
	menu.add_child(f)
	menu.move_child(f, 0)


## Qué hace cada tecla, a la derecha de la pausa.
func _controles() -> void:
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 22)
	g.add_theme_constant_override("v_separation", 12)
	menu.add_child(g)
	g.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	g.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	g.grow_vertical = Control.GROW_DIRECTION_BOTH
	g.offset_right = -190
	g.offset_left = -190
	for a in ["caminar", "apurar", "agacharse", "respirar", "interactuar", "arrastrar", "linterna", "reloj", "camara", "acercar"]:
		var k := _hacer_tecla(g, nombre_tecla(a), 26)
		k.size_flags_horizontal = Control.SIZE_SHRINK_END
		var l := _etiqueta(g, letra, 31, CREMA.darkened(0.10))
		l.text = Textos.d.controles[a]
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT


func menu_pausa(seguir: Callable, al_menu: Callable) -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var v := _marco()
	_sombra(0.74)
	_controles()
	var b := boton(v, Textos.ui("continuar"), seguir)
	boton(v, Textos.ui("opciones"), func(): menu_opciones(func(): menu_pausa(seguir, al_menu)))
	boton(v, Textos.ui("al_menu"), al_menu)
	boton(v, Textos.ui("salir"), func(): get_tree().quit())
	b.grab_focus()


func menu_opciones(volver: Callable) -> void:
	var v := _marco()
	_sombra(0.86)
	for o in [["sensibilidad", 0.2, 3.0], ["volumen", 0.0, 1.0], ["subtitulos", 0.8, 1.6], ["brillo", 0.7, 1.6]]:
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 30)
		v.add_child(h)
		var l := _etiqueta(h, letra, 36, CREMA)
		l.text = Textos.ui(o[0])
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		l.custom_minimum_size.x = 520
		var s := HSlider.new()
		s.min_value = o[1]
		s.max_value = o[2]
		s.step = 0.05
		s.value = Opciones.get(o[0])
		s.custom_minimum_size = Vector2(460, 48)
		s.modulate = Color(0.85, 0.72, 0.5)
		s.value_changed.connect(func(x):
			Opciones.set(o[0], x)
			Opciones.aplicar())
		h.add_child(s)
	_casilla(v, "invertir", func(x): Opciones.invertir = x, Opciones.invertir)
	_casilla(v, "reflejos", func(x): Opciones.reflejos = x, Opciones.reflejos)
	_casilla(v, "ventana", func(x):
		Opciones.completa = x
		get_window().mode = Window.MODE_FULLSCREEN if x else Window.MODE_WINDOWED, Opciones.completa)
	for o in [["imagen", "imagenes"], ["calidad", "calidades"], ["sustos", "sustos"]]:
		_vuelta(v, o[0], Textos.d[o[1]])
	_hueco(v, 24)
	boton(v, Textos.ui("volver"), volver).grab_focus()


## Un botón que pasa por varios valores.
func _vuelta(v: Node, clave: String, nombres: Array) -> void:
	var como := func() -> String: return "%s: %s" % [Textos.ui(clave), nombres[Opciones.get(clave)]]
	var b: Button
	b = boton(v, como.call(), func():
		Opciones.set(clave, (Opciones.get(clave) + 1) % nombres.size())
		Opciones.aplicar()
		b.text = como.call(), 36)


func _casilla(v: Node, clave: String, fn: Callable, valor: bool) -> void:
	var c := CheckButton.new()
	c.text = Textos.ui(clave)
	c.add_theme_font_override("font", letra)
	c.add_theme_font_size_override("font_size", 36)
	for n in ["font_color", "font_pressed_color"]:
		c.add_theme_color_override(n, CREMA)
	for n in ["font_hover_color", "font_focus_color", "font_hover_pressed_color"]:
		c.add_theme_color_override(n, OCRE.lightened(0.2))
	c.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	c.modulate = Color(0.95, 0.9, 0.8)
	c.button_pressed = valor
	c.toggled.connect(func(x):
		fn.call(x)
		Opciones.aplicar())
	c.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	v.add_child(c)


func _hueco(p: Node, h: float) -> void:
	var c := Control.new()
	c.custom_minimum_size.y = h
	p.add_child(c)
