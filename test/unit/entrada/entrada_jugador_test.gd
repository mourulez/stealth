extends GdUnitTestSuite

var _entrada: EntradaJugador
var _pulsadas: Dictionary[StringName, bool] = {}


func before_test() -> void:
	_pulsadas.clear()
	_entrada = auto_free(EntradaJugador.new())
	_entrada.lector_accion = func(accion: StringName) -> bool: return _pulsadas.get(accion, false)


func test_sin_ordenes_la_intencion_esta_vacia() -> void:
	var intencion := _entrada.consumir_intencion()
	assert_bool(intencion.tiene_destino_nuevo()).is_false()
	assert_bool(intencion.cancelar_destino).is_false()
	assert_bool(intencion.quiere_agacharse).is_false()
	assert_bool(intencion.quiere_atacar).is_false()


func test_orden_de_destino_se_consume_una_vez() -> void:
	_entrada.ordenar_destino(Vector3(1, 0, 2), IntencionJugador.MODO_CORRER)
	var intencion := _entrada.consumir_intencion()
	assert_that(intencion.nuevo_destino).is_equal(Vector3(1, 0, 2))
	assert_that(intencion.modo_destino).is_equal(IntencionJugador.MODO_CORRER)
	assert_bool(_entrada.consumir_intencion().tiene_destino_nuevo()).is_false()


func test_la_ultima_orden_sustituye_a_la_anterior() -> void:
	_entrada.ordenar_destino(Vector3(1, 0, 2), IntencionJugador.MODO_ANDAR)
	_entrada.ordenar_destino(Vector3(5, 0, 5), IntencionJugador.MODO_CORRER)
	assert_that(_entrada.consumir_intencion().nuevo_destino).is_equal(Vector3(5, 0, 5))


func test_cancelar_anula_el_destino_pendiente() -> void:
	_entrada.ordenar_destino(Vector3(1, 0, 2), IntencionJugador.MODO_ANDAR)
	_entrada.ordenar_cancelar()
	var intencion := _entrada.consumir_intencion()
	assert_bool(intencion.cancelar_destino).is_true()
	assert_bool(intencion.tiene_destino_nuevo()).is_false()


func test_lee_las_acciones_del_input_map() -> void:
	_pulsadas[EntradaJugador.ACCION_AGACHARSE] = true
	_pulsadas[EntradaJugador.ACCION_ATACAR] = true
	var intencion := _entrada.consumir_intencion()
	assert_bool(intencion.quiere_agacharse).is_true()
	assert_bool(intencion.quiere_atacar).is_true()


func test_accion_cancelar_movimiento_cancela() -> void:
	_pulsadas[EntradaJugador.ACCION_CANCELAR] = true
	assert_bool(_entrada.consumir_intencion().cancelar_destino).is_true()
