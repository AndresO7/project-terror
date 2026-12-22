extends Node
## Preferencias. Se guardan en user://opciones.cfg.
signal cambio

var sensibilidad := 1.0
var volumen := 0.8
var subtitulos := 1.0
var brillo := 1.0
var completa := true
const RUTA := "user://opciones.cfg"


func _ready() -> void:
	var c := ConfigFile.new()
	if c.load(RUTA) == OK:
		sensibilidad = c.get_value("o", "sensibilidad", 1.0)
		volumen = c.get_value("o", "volumen", 0.8)
		subtitulos = c.get_value("o", "subtitulos", 1.0)
		brillo = c.get_value("o", "brillo", 1.0)
		completa = c.get_value("o", "completa", true)
	aplicar(false)


func aplicar(guardar := true) -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(volumen, 0.0001)))
	cambio.emit()
	if guardar:
		var c := ConfigFile.new()
		for k in ["sensibilidad", "volumen", "subtitulos", "brillo", "completa"]:
			c.set_value("o", k, get(k))
		c.save(RUTA)
