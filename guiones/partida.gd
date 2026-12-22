extends Node
## Hasta dónde se llegó. Se guarda sola al empezar cada escena, en user://partida.cfg.

const RUTA := "user://partida.cfg"
## Cada noche del relato y la escena en que empieza.
const NOCHES := [1, 3, 4, 5, 6, 7, 9, 10, 11]
var escena := 0                ## por dónde va (0: no hay partida)
var llegado := 0               ## lo más lejos que se llegó, para elegir noche
var datos := {}
var activa := true             ## el autopiloto y las capturas no escriben nada


func _ready() -> void:
	var c := ConfigFile.new()
	if c.load(RUTA) == OK:
		escena = c.get_value("p", "escena", 0)
		llegado = c.get_value("p", "llegado", 0)
		datos = c.get_value("p", "datos", {})


func guardar(n: int, d: Dictionary) -> void:
	if not activa:
		return
	escena = n
	llegado = maxi(llegado, n)
	datos = d.duplicate(true)
	_escribir()


## Al terminar: la próxima vez se empieza de nuevo, pero las noches siguen abiertas.
func terminar() -> void:
	if activa:
		escena = 0
		_escribir()


func _escribir() -> void:
	var c := ConfigFile.new()
	c.set_value("p", "escena", escena)
	c.set_value("p", "llegado", llegado)
	c.set_value("p", "datos", datos)
	c.save(RUTA)


## Índice de la noche (0 a 8) a la que pertenece una escena.
static func noche_de(n: int) -> int:
	var k := 0
	for i in NOCHES.size():
		if NOCHES[i] <= n:
			k = i
	return k
