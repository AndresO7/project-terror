extends Escena
## El cartón. Anochecer en la carretera: vender ya o esperar.

var p: Puesto
var cesta: Node3D
var dee: Actor


func _init() -> void:
	conjunto = "campamento"


func preparar() -> void:
	mundo.luz("anochecer")
	mundo.fuego(0.8)
	Reloj.poner(19, 5)
	p = Puesto.crear(self)
	cesta = Materiales.pieza("cocina", "canasta")
	mundo.mesa.add_child(cesta)
	cesta.position = Vector3(-0.27, 0.816, 0.12)
	cesta.scale = Vector3.ONE * 0.85
	for t in dir.datos.canasta:
		echar(cesta, t)


func _exit_tree() -> void:
	if is_instance_valid(cesta):
		cesta.queue_free()


func jugar() -> void:
	Sonido.escenario({"lampara": 0.4, "grillos": 0.35, "viento": 0.2, "radio": 0.16}, 2.0)
	if dir.datos.canasta.is_empty():       # se empezó aquí con --escena=2
		dir.datos.canasta = ["matsutake_a", "matsutake_b", "amanita", "matsutake_roto"]
		for t in dir.datos.canasta:
			echar(cesta, t)
	j.colocar(0.9, 13.4, p.punto_balanza())
	ui.mirilla(true)
	await ui.fundir(0.0, 1.5)
	var cosas: Array = dir.datos.canasta.duplicate()
	var it := Interactivo.crear(self, p.punto_balanza(), Textos.ui("poner"), 1.75, 26.0)
	piloto_meta = it
	while not cosas.is_empty():
		await it.usado
		it.activo = false
		var t: String = cosas.pop_front()
		_sacar_de_cesta()
		p.poner_hongo(t)
		p.lyle.girar_cabeza(-6, -14)
		await esperar(0.55)
		if Bulto.familia(t) == "amanita":
			await _amanita(t)
		p.lyle.girar_cabeza(0, 0)
		it.activo = true
	it.quitar()
	piloto_meta = null
	# vender o esperar: el cartón sigue cambiando
	var vendido := false
	while not vendido:
		var k: int = await ui.elegir_de([Textos.ui("vender"), Textos.ui("esperar")], false)
		if k == 0:
			vendido = true
		else:
			var antes := p.precio
			p._t = maxf(p._t, 17.0)
			while p.precio == antes or p._escribiendo:
				await cuadro()
	p.cambia = false
	var pago := p.peso * 2.2 * p.precio
	dir.datos.vendido = pago
	await p.pagar(int(pago / 60.0))
	p.dejar_billetes(clampi(int(pago / 130.0), 1, 6))
	await esperar(0.6)
	# siempre sube después
	if p.precio < 400:
		p._i = 2
		await p.cambiar_precio()
	await _alguien()
	dee = actor("dee", "billetes", 2.75, 12.1)
	dee.rotation.y = atan2(dee.position.x - j.position.x, dee.position.z - j.position.z) - deg_to_rad(22)
	dee.colgar("agarre_i", Materiales.pieza("cocina", "billetes"), Transform3D(Basis.from_euler(Vector3(0, 0, PI / 2)), Vector3(0.02, 0, 0)))
	Sonido.efecto("paso_1", 0.4, dee.position)
	for i in 4:
		Sonido.efecto("billete", 0.35, dee.position + Vector3(0, 1.1, 0))
		await esperar(0.16)
	piloto_mira = dee.position + Vector3(0, 1.4, 0)
	j.puede_caminar = false
	await j.mirar_a(dee.position + Vector3(0, 1.38, 0), 0.9)
	dee.girar_cabeza(22, 16)
	await ui.decir("e2_duerme")
	await esperar(0.7)
	await ui.fundir(1.0, 1.4)


## Lyle mira por encima del hombro de quien juega, hacia la carretera.
func _alguien() -> void:
	var f: Vector3 = mundo.orilla_.bajo_la_farola()
	var q := quien_en(f.x + 0.15, f.z)
	q.callar()
	q.mirar_hacia(j.global_position, 10.0)
	await esperar(0.8)
	p.lyle.girar_cabeza(-14, 4)
	await esperar(1.5)
	await ui.decir("e2_alguien")
	await ui.elegir("e2_no")
	await esperar(1.1)
	await ui.decir("e2_ah")
	p.lyle.girar_cabeza(0, -14)
	Sonido.efecto("billete", 0.35, p.lyle.global_position + Vector3(0, 1.2, 0))
	var t := 0.0
	var visto := 0.0
	while t < 6.5 and visto < 1.3:
		var dt := await cuadro()
		t += dt
		if dir.piloto:
			piloto_mira = q.global_position + Vector3(0, 1.3, 0)
		if lejos_de_la_vista(q.global_position + Vector3(0, 1.3, 0)) < 22.0:
			visto += dt
			t = minf(t, 5.0)
	if visto > 0.2:      # parpadea la lámpara; cuando vuelve, no hay nadie
		for k in 2:
			mundo.orilla_.farola_prendida(false)
			Sonido.efecto("clic", 0.25, f)
			await esperar(0.09)
			mundo.orilla_.farola_prendida(true)
			await esperar(0.16)
		mundo.orilla_.farola_prendida(false)
		q.visible = false
		Sonido.efecto("golpe_sordo", 0.30, null, 0.0)
		await esperar(0.85)
		mundo.orilla_.farola_prendida(true)
		await esperar(1.3)
	q.queue_free()
	piloto_mira = null


func _sacar_de_cesta() -> void:
	var hs := cesta.get_children().filter(func(n): return n is Node3D and not n.is_queued_for_deletion() and n.get_index() > 0)
	for i in range(cesta.get_child_count() - 1, -1, -1):
		var n := cesta.get_child(i)
		if not n.is_queued_for_deletion() and n.name != "canasta":
			n.queue_free()
			return


## La separa con un lápiz, sin tocarla.
func _amanita(t: String) -> void:
	p.lyle.poner_pose("cuenta")
	var lapiz := Materiales.pieza("cocina", "lapiz")
	p.lyle.colgar("agarre_d", lapiz, Transform3D(Basis.from_euler(Vector3(0, 0, 0)), Vector3.ZERO))
	await esperar(0.35)
	var h := p.quitar_ultimo(t)
	Sonido.efecto("lapiz", 0.4, h.global_position)
	h.reparent(mundo.mesa)
	p.tree_exiting.connect(h.queue_free)
	var tw := create_tween().set_trans(Tween.TRANS_SINE)
	tw.tween_property(h, "position", Vector3(0.22, 0.835, -0.27), 0.8)
	await tw.finished
	await ui.decir("e2_amanita")
	p.lyle.soltar("agarre_d")
	p.lyle.poner_pose("mostrador")


func plano(_n: int) -> void:
	if dir.args.has("farola"):
		var f: Vector3 = mundo.orilla_.bajo_la_farola()
		var q := quien_en(f.x + 0.15, f.z)
		j.colocar(0.9, 13.0, Vector3(f.x, 1.3, f.z))
		q.mirar_hacia(j.global_position, 10.0)
		return
	for t in ["matsutake_a", "matsutake_b", "matsutake_roto"]:
		p.poner_hongo(t)
	p._aguja = p.peso
	p.cambia = false
	cesta.visible = false
	j.colocar(0.52, 11.72, Vector3(0.40, 1.07, 10.3), 1.50)
	j.fov = 60.0
	j.cam.fov = 60.0
	p.lyle.girar_cabeza(-4, -8)
