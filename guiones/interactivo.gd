class_name Interactivo
extends Node3D
## Un punto del mundo que se puede usar con E cuando está cerca y a la vista.

signal usado

@export var texto := ""
@export var radio := 1.7
@export var angulo := 22.0       ## grados desde el centro de la mirada
var activo := true
var usos := 0


static func crear(padre: Node, pos: Vector3, txt: String, r := 1.7, ang := 22.0) -> Interactivo:
	var i := Interactivo.new()
	i.texto = txt
	i.radio = r
	i.angulo = ang
	padre.add_child(i)
	i.global_position = pos
	return i


func _enter_tree() -> void:
	add_to_group("interactivo")


func usar() -> void:
	usos += 1
	usado.emit()


func quitar() -> void:
	activo = false
	queue_free()
