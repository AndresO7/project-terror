extends Node
## La hora del juego. No hay hora en la interfaz: solo se ve en la muñeca.

signal segundo(s: int)

var hora := 16.0 * 3600.0        ## segundos desde medianoche
var velocidad := 1.0
var andando := true
var minuto_trabado := false      ## los segundos dan la vuelta y el minuto no cambia
var _ultimo := -1
var textura: ImageTexture
var _img: Image
var _dibujado := ""

const SEG := {"0": "abcdef", "1": "bc", "2": "abged", "3": "abgcd", "4": "fgbc", "5": "afgcd", "6": "afgedc", "7": "abc", "8": "abcdefg", "9": "abcdfg"}
const TINTA := Color(0.07, 0.085, 0.07)
const FONDO := Color(0.50, 0.55, 0.42)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	_img = Image.create(460, 300, true, Image.FORMAT_RGB8)
	textura = ImageTexture.create_from_image(_img)
	_dibujar()


func poner(h: int, m: int, s := 0.0) -> void:
	hora = h * 3600.0 + m * 60.0 + s
	_ultimo = int(hora) % 60
	_dibujar()


func _process(dt: float) -> void:
	if andando:
		avanzar(dt * velocidad)


func avanzar(ds: float) -> void:
	var antes := hora
	hora += ds
	if minuto_trabado and int(antes / 60.0) != int(hora / 60.0):
		hora -= 60.0
	hora = fposmod(hora, 86400.0)
	var s := int(hora) % 60
	if s != _ultimo:
		_ultimo = s
		_dibujar()
		segundo.emit(s)


func texto() -> String:
	var t := int(hora)
	var h := (t / 3600) % 12
	if h == 0:
		h = 12
	return "%d:%02d:%02d" % [h, (t / 60) % 60, t % 60]


func _rect(x: float, y: float, w: float, h: float, c := TINTA) -> void:
	_img.fill_rect(Rect2i(int(x), int(y), int(w), int(h)), c)


func _digito(d: String, x: float, y: float, w: float, h: float) -> void:
	var g := w * 0.17
	var e := g * 0.35
	for k in "abcdefg":
		var c := TINTA if k in SEG[d] else FONDO.lerp(TINTA, 0.07)
		match k:
			"a": _rect(x + e + g * 0.5, y, w - 2 * e - g, g, c)
			"g": _rect(x + e + g * 0.5, y + h / 2 - g / 2, w - 2 * e - g, g, c)
			"d": _rect(x + e + g * 0.5, y + h - g, w - 2 * e - g, g, c)
			"f": _rect(x, y + e + g * 0.4, g, h / 2 - e - g * 0.6, c)
			"b": _rect(x + w - g, y + e + g * 0.4, g, h / 2 - e - g * 0.6, c)
			"e": _rect(x, y + h / 2 + e * 0.5, g, h / 2 - e - g * 0.6, c)
			"c": _rect(x + w - g, y + h / 2 + e * 0.5, g, h / 2 - e - g * 0.6, c)


func _dibujar() -> void:
	if _img == null:
		return
	var t := texto()
	if t == _dibujado:
		return
	_dibujado = t
	_img.fill(FONDO)
	_rect(14, 40, 432, 5, FONDO.lerp(TINTA, 0.55))
	_rect(14, 262, 432, 5, FONDO.lerp(TINTA, 0.55))
	var p := t.split(":")
	var x := 12.0
	var hh := p[0].lpad(2, " ")
	for c in hh:
		if c != " ":
			_digito(c, x, 74, 64, 164)
		x += 76
	_rect(x + 1, 118, 13, 16)
	_rect(x + 1, 180, 13, 16)
	x += 25
	for c in p[1]:
		_digito(c, x, 74, 64, 164)
		x += 76
	x += 3
	for c in p[2]:
		_digito(c, x, 128, 46, 110)
		x += 54
	# A o P: antes o después del mediodía
	_rect(400, 76, 8, 30)
	_rect(419, 76, 8, 30 if hora < 43200.0 else 16)
	_rect(400, 76, 27, 6)
	_rect(400, 89, 27, 6)
	_img.generate_mipmaps()
	textura.update(_img)
