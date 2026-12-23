extends Mundo
## El bosque de la escena 1 y el tronco caído de la 3.

const TRONCO := Vector2(9.5, -7.0)      ## centro del tronco caído
const CAMA := Vector2(9.2, -5.35)       ## el musgo donde duerme el jugador (al sur del tronco)
const SALIDA := Vector2(-9.0, 9.0)      ## el sendero a la carretera
const HECHA := Vector2(-3.6, 6.9)       ## donde alguien dejó una cama tendida, a un lado del sendero
var farol: Node3D
var luz_farol: OmniLight3D
var carpa: Node3D


func armar() -> void:
	relieve = 0.42
	limites = Rect2(-13, -20, 31, 32)
	caminos = [[PackedVector2Array([Vector2(-2, 3.0), Vector2(-6, 6.5), SALIDA, Vector2(-16, 15), Vector2(-30, 24)]), 0.75]]
	musgos = [{"c": CAMA, "r": 2.0, "f": 1.0}, {"c": Vector2(-5, -9), "r": 2.4, "f": 0.75}, {"c": Vector2(4, 5), "r": 2.0, "f": 0.7}, {"c": Vector2(3, -14), "r": 2.6, "f": 0.8}]
	planos = [{"c": CAMA, "r": 1.7, "y": 0.0}, {"c": HECHA, "r": 1.4, "y": 0.02}, {"c": Vector2(0, 0), "r": 1.2, "y": 0.02}]
	terreno(84, 0.5, Vector2(2, -4))
	var t := Materiales.modelo("tronco_caido")
	poner(t, TRONCO.x, TRONCO.y, 0.10, 1.0, 0.0)
	t.position.y = altura(CAMA.x, CAMA.y) - 0.06
	var e := Vector2(cos(0.10), -sin(0.10)) * 3.3
	plataformas.append({"tipo": "tira", "a": TRONCO - e, "b": TRONCO + e, "r": 0.50, "y": t.position.y + 0.99})
	# el paso natural para subir: un tocón y una piedra
	var s := Materiales.pieza("plantas", "tocon")
	poner(s, TRONCO.x + 2.05, TRONCO.y + 0.62, 0.4, 1.15)
	plataformas.append({"tipo": "disco", "c": Vector2(TRONCO.x + 2.05, TRONCO.y + 0.62), "r": 0.50, "y": s.position.y + 0.50})
	var libre := func(x: float, z: float, r: float) -> bool:
		var p := Vector2(x, z)
		if p.distance_to(CAMA) < 3.0 + r or p.distance_to(Vector2.ZERO) < 2.2 + r or p.distance_to(HECHA) < 3.0 + r:
			return false
		if absf(x - TRONCO.x) < 4.4 and absf(z - TRONCO.y) < 1.5 + r:
			return false
		if _dist_linea(caminos[0][0], p) < 2.3 + r:
			return false
		if Geometry2D.get_closest_point_to_segment(p, Vector2(7.6, -4.0), Vector2(0.5, 1.4)).distance_to(p) < 1.7 + r:      # lo que se ve al amanecer
			return false
		for b in libres:
			if p.distance_to(b) < 1.25 + r:
				return false
		return true
	bosque(118, Rect2(-34, -40, 74, 72), 2.7, libre, 24.0, Vector2(2, -4))
	var bajo := func(x: float, z: float, r: float) -> bool:
		var p := Vector2(x, z)
		if p.distance_to(CAMA) < 1.55 or p.distance_to(HECHA) < 1.0 or _dist_linea(caminos[0][0], p) < 0.6:
			return false
		if absf(x - TRONCO.x) < 3.6 and absf(z - TRONCO.y) < 0.62:
			return false
		for b in libres:
			if p.distance_to(b) < 0.30 + r:
				return false
		return true
	sotobosque(Vector2(1.5, -4), 15.0, bajo)
	aire.bancos([Vector4(-12, -14, 15, 3.4), Vector4(4, -20, 17, 3.6), Vector4(17, -14, 15, 3.4), Vector4(20, 2, 14, 3.2), Vector4(12, 11, 15, 3.2), Vector4(-3, 13, 15, 3.0), Vector4(-15, 5, 14, 3.2), Vector4(-17, -4, 14, 3.4), Vector4(-6, -27, 20, 4.0), Vector4(14, -28, 20, 4.0)])
	carpa = Materiales.modelo("carpa_inundada")
	poner(carpa, 5.2, -2.2, 0.7)
	farol = Materiales.modelo("lampara_gas")
	var tc := Materiales.pieza("plantas", "tocon")
	poner(tc, SALIDA.x + 1.3, SALIDA.y - 0.4, 1.0)
	add_child(farol)
	farol.position = tc.position + Vector3(0, 0.445, 0)
	obstaculos.append(Vector3(SALIDA.x + 1.3, SALIDA.y - 0.4, 0.3))
	luz_farol = OmniLight3D.new()
	luz_farol.light_color = Color(1.0, 0.72, 0.38)
	luz_farol.light_energy = 1.6
	luz_farol.omni_range = 6.0
	luz_farol.shadow_enabled = true
	add_child(luz_farol)
	luz_farol.position = farol.position + Vector3(0, 0.36, 0)


## Los sitios de los bultos: el bosque los respeta.
var libres: Array[Vector2] = [Vector2(0, 0), Vector2(2.6, -2.2), Vector2(-2.2, -3.4), Vector2(0.9, -5.6), Vector2(4.4, -8.6), Vector2(-4.6, -6.2),
	Vector2(-1.6, -9.6), Vector2(5.6, 2.4), Vector2(1.4, -12.6), Vector2(2.3, -12.9), Vector2(3.2, -13.2), Vector2(-3.4, -7.4)]


func reponer() -> void:
	carpa.visible = false
	luz_farol.visible = true
	luz("tarde")
