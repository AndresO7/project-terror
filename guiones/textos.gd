extends Node
## Todos los textos de la demo salen de datos/dialogos.json.
var d: Dictionary


func _enter_tree() -> void:
	d = JSON.parse_string(FileAccess.get_file_as_string("res://datos/dialogos.json"))


func ui(clave: String) -> String:
	return d.ui[clave]


func linea(clave: String) -> Array:
	return d.lineas[clave]


const UNOS := ["", "una", "dos", "tres", "cuatro", "cinco", "seis", "siete", "ocho", "nueve", "diez", "once", "doce", "trece", "catorce", "quince", "dieciséis", "diecisiete", "dieciocho", "diecinueve", "veinte",
	"veintiuno", "veintidós", "veintitrés", "veinticuatro", "veinticinco", "veintiséis", "veintisiete", "veintiocho", "veintinueve"]
const DIEZ := {30: "treinta", 40: "cuarenta", 50: "cincuenta"}

## La hora en palabras, como la dice el teléfono: «las seis y doce».
func hora(segundos: float) -> String:
	var m := int(segundos / 60.0)
	var h := (m / 60) % 12
	m %= 60
	if h == 0:
		h = 12
	var t: String = ("la " if h == 1 else "las ") + UNOS[h]
	if m == 0:
		return t + " en punto"
	if m < 30:
		return t + " y " + ("uno" if m == 1 else UNOS[m])
	return t + " y " + DIEZ[m / 10 * 10] + ("" if m % 10 == 0 else " y " + ("uno" if m % 10 == 1 else UNOS[m % 10]))


func opciones(clave: String) -> Array:
	return d.opciones[clave]
