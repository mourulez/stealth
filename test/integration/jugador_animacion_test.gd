extends GdUnitTestSuite
## Al cambiar de estado, el AnimationTree viaja al nodo esperado (se comprueba el
## playback, no la imagen).

var _e: EscenarioPrueba


func before_test() -> void:
	var sin_obstaculos: Array[AABB] = []
	_e = EscenarioPrueba.crear(sin_obstaculos, Vector3.ZERO)
	add_child(_e)
	await _e.preparar()


func after_test() -> void:
	EscenarioPrueba.liberar(_e)


func _nodo_actual() -> StringName:
	var arbol: AnimationTree = _e.jugador.get_node("%AnimationTree")
	var reproduccion: AnimationNodeStateMachinePlayback = arbol.get(&"parameters/playback")
	return reproduccion.get_current_node()


func _esperar_nodo(nodo: StringName) -> void:
	await _e.esperar(func() -> bool: return _nodo_actual() == nodo, 30)
	assert_that(_nodo_actual()).is_equal(nodo)


func test_reposo_y_andar_usan_locomocion() -> void:
	await _esperar_nodo(ControlAnimacionJugador.NODO_LOCOMOCION)
	_e.ordenar(Vector3(5, 0, 0))
	await _e.frames(5)
	assert_that(_nodo_actual()).is_equal(ControlAnimacionJugador.NODO_LOCOMOCION)


func test_agacharse_viaja_a_agachado() -> void:
	_e.pulsar(EntradaJugador.ACCION_AGACHARSE)
	await _esperar_nodo(ControlAnimacionJugador.NODO_AGACHADO)


func test_atacar_viaja_a_atacar_y_vuelve() -> void:
	_e.pulsar(EntradaJugador.ACCION_ATACAR)
	await _esperar_nodo(ControlAnimacionJugador.NODO_ATACAR)
	await _esperar_nodo(ControlAnimacionJugador.NODO_LOCOMOCION)


func test_morir_viaja_a_morir() -> void:
	_e.jugador.matar()
	await _esperar_nodo(ControlAnimacionJugador.NODO_MORIR)


func test_la_mezcla_sigue_a_la_velocidad() -> void:
	_e.ordenar(Vector3(10, 0, 0), IntencionJugador.MODO_CORRER)
	await _e.frames(20)
	var arbol: AnimationTree = _e.jugador.get_node("%AnimationTree")
	assert_float(arbol.get(&"parameters/locomocion/blend_position")).is_equal_approx(1.0, 0.01)
