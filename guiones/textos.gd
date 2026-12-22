extends Node
## Todos los textos de la demo salen de datos/dialogos.json.
var d: Dictionary


func _enter_tree() -> void:
	d = JSON.parse_string(FileAccess.get_file_as_string("res://datos/dialogos.json"))


func ui(clave: String) -> String:
	return d.ui[clave]


func linea(clave: String) -> Array:
	return d.lineas[clave]


func opciones(clave: String) -> Array:
	return d.opciones[clave]
