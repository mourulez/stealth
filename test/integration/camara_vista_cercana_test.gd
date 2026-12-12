extends GdUnitTestSuite
## La cámara real en la vista cercana con la jugadora real: se coloca a su espalda
## y no atraviesa un muro que tenga detrás. Arrastrar gira alrededor de ella.
##
## El seguimiento se avanza a mano ([method CamaraSeguimiento.actualizar]) con un
## delta fijo tras cada tick físico, para no depender de los frames de proceso.

const INICIO := Vector3.ZERO
## Muro alto a la espalda (sur, +Z) de la jugadora, que empieza mirando al norte.
const MURO := AABB(Vector3(-3, 0, 1.0), Vector3(6, 3, 0.5))
const DELTA := 1.0 / 60.0

var _e: EscenarioPrueba
var _camara: CamaraSeguimiento


func after_test() -> void:
	EscenarioPrueba.liberar(_e)


func _preparar(obstaculos: Array[AABB]) -> void:
	_e = EscenarioPrueba.crear(obstaculos, INICIO)
	add_child(_e)
	await _e.preparar()
	_camara = CamaraSeguimiento.new()
	_camara.ajustes = preload("res://features/camara/ajustes_camara.tres")
	_camara.objetivo = _e.jugador
	_e.add_child(_camara)
	_camara.set_process(false)
	_camara.fijar_distancia(0.0)


func _avanzar(frames: int) -> void:
	for i: int in frames:
		await _e.frames(1)
		_camara.actualizar(DELTA)


func test_con_un_muro_detras_la_camara_queda_entre_el_muro_y_la_jugadora() -> void:
	var obstaculos: Array[AABB] = [MURO]
	await _preparar(obstaculos)
	# Sin el muro, la cámara estaría al otro lado.
	var ajustes := _camara.ajustes
	var foco := _e.jugador.global_position + Vector3.UP * ajustes.altura_foco_cercana
	var libre := CamaraSeguimiento.calcular_pose(foco, ajustes.distancia_minima, 0.0, ajustes)
	assert_float(libre.origin.z).is_greater(MURO.end.z)
	await _avanzar(60)
	var posicion := _camara.global_position
	assert_float(posicion.z).is_less(MURO.position.z)
	assert_float(posicion.z).is_greater(_e.jugador.global_position.z)


func test_gira_hasta_quedar_a_la_espalda_de_la_jugadora() -> void:
	var obstaculos: Array[AABB] = []
	await _preparar(obstaculos)
	# Mirando al este (+X): la cámara debe acabar al oeste, mirando al este.
	_e.jugador.rotation.y = -PI / 2.0
	await _avanzar(120)
	assert_float(_camara.global_position.x).is_less(-2.0)
	assert_float((-_camara.global_basis.z).dot(Vector3.RIGHT)).is_greater(0.9)


func test_arrastrar_gira_alrededor_de_la_jugadora() -> void:
	var obstaculos: Array[AABB] = []
	await _preparar(obstaculos)
	# Hasta que el foco se asienta en la altura de la vista cercana.
	await _avanzar(120)
	var foco := _e.jugador.global_position + Vector3.UP * _camara.ajustes.altura_foco_cercana
	var foco_en_pantalla := _camara.unproject_position(foco)
	var altura := _camara.global_position.y
	# El mundo hacia la derecha: la vista mira a la derecha (al este).
	_camara.aplicar_arrastre(Vector2(150, 0))
	await _avanzar(30)
	assert_float((-_camara.global_basis.z).x).is_greater(0.1)
	assert_that(_camara.unproject_position(foco)).is_equal_approx(
		foco_en_pantalla, Vector2.ONE * 2.0
	)
	# Hacia abajo: mira más desde arriba, sin dejar de mirarla.
	_camara.aplicar_arrastre(Vector2(0, 100))
	await _avanzar(30)
	assert_float(_camara.global_position.y).is_greater(altura + 0.3)
	assert_that(_camara.unproject_position(foco)).is_equal_approx(
		foco_en_pantalla, Vector2.ONE * 2.0
	)
