extends Node
## Preferencias. Se guardan en user://opciones.cfg.
signal cambio

var sensibilidad := 1.0
var volumen := 0.8
var subtitulos := 1.0
var brillo := 1.0
var completa := true
var reflejos := true
var invertir := false            ## el ratón, de arriba abajo
var sustos := 1                  ## 1 con golpe de sonido, 0 sin
var calidad := 2                 ## 0 rápida, 1 media, 2 alta
var imagen := 1                  ## 0 nítida, 1 consola, 2 gruesa
const RUTA := "user://opciones.cfg"


func _ready() -> void:
	var c := ConfigFile.new()
	if c.load(RUTA) == OK:
		sensibilidad = c.get_value("o", "sensibilidad", 1.0)
		volumen = c.get_value("o", "volumen", 0.8)
		subtitulos = c.get_value("o", "subtitulos", 1.0)
		brillo = c.get_value("o", "brillo", 1.0)
		completa = c.get_value("o", "completa", true)
		reflejos = c.get_value("o", "reflejos", true)
		invertir = c.get_value("o", "invertir", false)
		imagen = c.get_value("o", "imagen", 1)
		sustos = c.get_value("o", "sustos", 1)
		calidad = c.get_value("o", "calidad", 2)
	aplicar(false)


func aplicar(guardar := true) -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(volumen, 0.0001)))
	cambio.emit()
	if guardar:
		var c := ConfigFile.new()
		for k in ["sensibilidad", "volumen", "subtitulos", "brillo", "completa", "reflejos", "invertir", "imagen", "sustos", "calidad"]:
			c.set_value("o", k, get(k))
		c.save(RUTA)
