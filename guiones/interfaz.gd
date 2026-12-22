class_name Interfaz
extends CanvasLayer
## Subtítulos, opciones, avisos de interacción, fundidos, títulos y menús.
## Nada es blanco puro: el papel es crema. La caja vive abajo y no tapa lo que hay que mirar.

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
		punto.draw_circle(Vector2.ZERO, 2.0, Color(CREMA, 0.8 * _punto_a)))
	add_child(punto)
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
	aviso = _etiqueta(abajo, letra_i, 29, CREMA.darkened(0.12))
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


func _process(dt: float) -> void:
	punto.queue_redraw()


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
		await get_tree().process_frame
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
	var t := _uso if _uso != "" else _pista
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


# ------------------------------------------------------------ menús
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


func menu_principal(jugar: Callable) -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var v := _marco()
	var t := _etiqueta(v, letra, 84, CREMA)
	t.text = Textos.d.titulo
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_hueco(v, 46)
	var b := boton(v, Textos.ui("jugar"), jugar)
	boton(v, Textos.ui("opciones"), func(): menu_opciones(func(): menu_principal(jugar)))
	boton(v, Textos.ui("salir"), func(): get_tree().quit())
	_hueco(v, 60)
	var a := _etiqueta(v, letra_i, 27, CREMA.darkened(0.25))
	a.text = Textos.d.aviso
	a.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.grab_focus()


func menu_pausa(seguir: Callable, al_menu: Callable) -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var v := _marco()
	var f := ColorRect.new()
	f.color = Color(TINTA, 0.72)
	f.set_anchors_preset(Control.PRESET_FULL_RECT)
	menu.add_child(f)
	menu.move_child(f, 0)
	var b := boton(v, Textos.ui("continuar"), seguir)
	boton(v, Textos.ui("opciones"), func(): menu_opciones(func(): menu_pausa(seguir, al_menu)))
	boton(v, Textos.ui("al_menu"), al_menu)
	boton(v, Textos.ui("salir"), func(): get_tree().quit())
	b.grab_focus()


func menu_opciones(volver: Callable) -> void:
	var v := _marco()
	var f := ColorRect.new()
	f.color = Color(TINTA, 0.86)
	f.set_anchors_preset(Control.PRESET_FULL_RECT)
	menu.add_child(f)
	menu.move_child(f, 0)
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
	var c := CheckButton.new()
	c.text = Textos.ui("ventana")
	c.add_theme_font_override("font", letra)
	c.add_theme_font_size_override("font_size", 36)
	for n in ["font_color", "font_pressed_color"]:
		c.add_theme_color_override(n, CREMA)
	for n in ["font_hover_color", "font_focus_color", "font_hover_pressed_color"]:
		c.add_theme_color_override(n, OCRE.lightened(0.2))
	c.modulate = Color(0.95, 0.9, 0.8)
	c.button_pressed = Opciones.completa
	c.toggled.connect(func(x):
		Opciones.completa = x
		get_window().mode = Window.MODE_FULLSCREEN if x else Window.MODE_WINDOWED
		Opciones.aplicar())
	c.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	v.add_child(c)
	_hueco(v, 24)
	boton(v, Textos.ui("volver"), volver).grab_focus()


func _hueco(p: Node, h: float) -> void:
	var c := Control.new()
	c.custom_minimum_size.y = h
	p.add_child(c)
