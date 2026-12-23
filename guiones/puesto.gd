class_name Puesto
extends Node3D
## El trato con Lyle: balanza con aguja que rebota, cartón que cambia, cuenta de billetes.
## Se usa en las escenas 2 y 3.

const PESOS := {"matsutake_a": 0.16, "matsutake_b": 0.11, "matsutake_roto": 0.19, "amanita": 0.10, "blanco": 0.055}  ## kilos, generosos para que la aguja se note

var mundo: Mundo
var esc: Escena
var lyle: Actor
var peso := 0.0
var _aguja := 0.0
var _vel := 0.0
var aguja: Node3D
var plato: Node3D
var precio := 280
var _i := 0
var _t := 0.0
var cambia := true
var en_plato: Array[Node3D] = []
var billetes: Node3D
var _escribiendo := false


static func crear(e: Escena, x_lyle := 0.0) -> Puesto:
	var p := Puesto.new()
	p.esc = e
	p.mundo = e.mundo
	e.add_child(p)
	var u: Vector2 = e.mundo.PUESTO
	p.lyle = e.actor("lyle", "mostrador", u.x + 0.08 + x_lyle, u.y - 0.64, PI)
	p.aguja = e.mundo.balanza.find_child("aguja", true, false)
	p.plato = e.mundo.balanza.find_child("plato", true, false)
	p.escribir(280)
	return p


func _exit_tree() -> void:
	for h in en_plato:
		if is_instance_valid(h):
			h.queue_free()
	if is_instance_valid(aguja):
		aguja.rotation = Vector3.ZERO
	if is_instance_valid(plato):
		plato.position.y = 0.255


func punto_balanza() -> Vector3:
	return mundo.balanza.global_position + Vector3(0, 0.22, 0)


func escribir(n: int) -> void:
	precio = n
	mundo.escribir(str(n), 330)


## Lyle borra con la manga y escribe otro.
func cambiar_precio() -> void:
	if _escribiendo:
		return
	_escribiendo = true
	_i = (_i + 1) % Textos.d.carton.precios.size()
	Sonido.efecto("manga", 0.5, mundo.carton.global_position)
	lyle.girar_cabeza(-24, -12)
	var tw := create_tween()
	tw.tween_property(mundo.letras, "modulate:a", 0.55, 0.35)
	tw.parallel().tween_property(mundo.carton, "rotation:z", deg_to_rad(-2.5), 0.12)
	tw.tween_property(mundo.carton, "rotation:z", deg_to_rad(4), 0.12)
	tw.tween_property(mundo.carton, "rotation:z", deg_to_rad(2), 0.12)
	await esc.esperar(0.45)
	mundo.letras.text = ""
	mundo.letras.modulate.a = 1.0
	await esc.esperar(0.6)
	Sonido.efecto("marcador", 0.45, mundo.carton.global_position)
	var s := str(int(Textos.d.carton.precios[_i]))
	for k in s.length():
		mundo.letras.text = s.substr(0, k + 1)
		await esc.esperar(0.22)
	precio = int(s)
	await esc.esperar(0.5)
	lyle.girar_cabeza(0, 0)
	_escribiendo = false


func poner_hongo(tipo: String, blanco := false) -> void:
	var h: Node3D
	if blanco:
		h = esc._blanco()
	else:
		h = Materiales.pieza("hongos", tipo)
	plato.add_child(h)
	var i := en_plato.size()
	var a := i * 2.4
	var r := 0.012 + 0.017 * sqrt(i) * (1.3 if not blanco else 1.0)
	h.position = Vector3(cos(a) * r, 0.052 + 0.010 * i * (1.0 if not blanco else 0.35), sin(a) * r)
	h.rotation = Vector3(1.25 if not blanco else 0.3 * sin(a), a, 0.2)
	en_plato.append(h)
	peso += PESOS[tipo]
	_vel -= 1.6
	Sonido.efecto("balanza", 0.55, plato.global_position)


func quitar_ultimo(tipo: String) -> Node3D:
	peso -= PESOS[tipo]
	return en_plato.pop_back()


func _process(dt: float) -> void:
	# aguja: resorte con rebote; 2 kg son 300 grados
	var falta := minf(dt, 0.25)
	while falta > 0.0:
		var h := minf(falta, 0.01)
		falta -= h
		_vel += ((peso - _aguja) * 95.0 - _vel * 4.2) * h
		_aguja += _vel * h
	aguja.rotation.z = deg_to_rad(150.0 - clampf(_aguja / 2.0, -0.02, 1.02) * 300.0)
	plato.position.y = 0.255 - clampf(_aguja, 0.0, 2.0) * 0.016
	if cambia:
		_t += dt
		if _t > 25.0:
			_t = 0.0
			cambiar_precio()


## Cuenta billetes: cambia de pose y deja el fajo en la mesa.
func pagar(n: int) -> void:
	lyle.poner_pose("cuenta")
	var fajo := Materiales.pieza("cocina", "billetes")
	fajo.scale = Vector3.ONE * 0.9
	lyle.colgar("agarre_i", fajo, Transform3D(Basis.from_euler(Vector3(0, 0, PI / 2)), Vector3(0.02, 0, 0)))
	for i in clampi(n, 3, 14):
		Sonido.efecto("billete", 0.4, lyle.global_position + Vector3(0, 1.2, 0))
		await esc.esperar(0.17)


func dejar_billetes(n: int) -> void:
	lyle.soltar("agarre_i")
	lyle.poner_pose("mostrador")
	billetes = Node3D.new()
	mundo.mesa.add_child(billetes)
	billetes.position = Vector3(0.18, 0.818, -0.24)
	for i in n:
		var b := Materiales.pieza("cocina", "billetes")
		billetes.add_child(b)
		b.position.y = i * 0.0095
		b.rotation.y = 0.3 + 0.12 * sin(i * 3.0)
	tree_exiting.connect(billetes.queue_free)
	Sonido.efecto("papel", 0.4, billetes.global_position)
