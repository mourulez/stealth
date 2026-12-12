extends GdUnitTestSuite
## Arrastrar sobre la escena del prototipo (eventos reales): el toque sigue
## ordenando al pulsar, el arrastre deshace esa orden y aparta la vista, y soltar
## un toque que ordenó pide recentrarla.

## Suelo libre en la sala de salida, por la izquierda del jugador en pantalla.
const PUNTO_SUELO := Vector3(2.5, 0.0, 6.0)
const OTRO_PUNTO_SUELO := Vector3(3.0, 0.0, 8.0)

var _p: PrototipoPrueba


func before_test() -> void:
	_p = await PrototipoPrueba.crear(self)


func after_test() -> void:
	_p.liberar()


func test_soltar_un_toque_que_ordena_pide_recentrar() -> void:
	var posicion := _p.en_pantalla(PUNTO_SUELO)
	_p.toque(0, posicion, true)
	# Moverse dentro del umbral sigue siendo un toque.
	_p.arrastre(0, posicion + Vector2(5, 5))
	assert_int(_p.recentrados).is_equal(0)
	_p.toque(0, posicion + Vector2(5, 5), false)
	assert_int(_p.recentrados).is_equal(1)
	assert_int(_p.arrastres.size()).is_equal(0)
	assert_int(_p.ordenes.size()).is_equal(1)


func test_arrastrar_deshace_la_orden_del_toque_y_aparta_la_vista() -> void:
	_p.tocar(_p.en_pantalla(OTRO_PUNTO_SUELO))
	_p.tiempo += 1.0
	var recentrados := _p.recentrados
	var inicio := _p.en_pantalla(PUNTO_SUELO)
	_p.toque(0, inicio, true)
	assert_int(_p.ordenes.size()).is_equal(2)
	_p.arrastre(0, inicio + Vector2(40, 0))
	# Vuelve a la orden previa y el arrastre trae todo lo recorrido desde el origen.
	assert_int(_p.ordenes.size()).is_equal(3)
	assert_float(_p.distancia_de_orden(2, OTRO_PUNTO_SUELO)).is_less(0.1)
	assert_int(_p.arrastres.size()).is_equal(1)
	assert_that(_p.arrastres[0]).is_equal(Vector2(40, 0))
	assert_bool(_p.camara.desvio().es_nulo()).is_false()
	_p.arrastre(0, inicio + Vector2(60, 10))
	assert_that(_p.arrastres[1]).is_equal(Vector2(20, 10))
	_p.toque(0, inicio + Vector2(60, 10), false)
	assert_int(_p.ordenes.size()).is_equal(3)
	assert_int(_p.recentrados).is_equal(recentrados)


func test_arrastrar_sin_orden_previa_no_mueve_al_jugador() -> void:
	var inicio := _p.en_pantalla(PUNTO_SUELO)
	_p.toque(0, inicio, true)
	_p.arrastre(0, inicio + Vector2(0, 50))
	_p.toque(0, inicio + Vector2(0, 50), false)
	assert_int(_p.ordenes.size()).is_equal(1)
	assert_int(_p.cancelaciones).is_equal(1)
	await _p.esperar(func() -> bool: return false, 5)
	assert_that(_p.jugador.estado_actual()).is_equal(EstadoJugador.REPOSO)


func test_en_la_vista_lejana_lo_que_hay_en_el_foco_sigue_al_dedo() -> void:
	var camara := _p.camara
	var t := CamaraSeguimiento.transicion(camara.distancia_objetivo(), camara.ajustes)
	assert_float(t).is_equal(0.0)
	var foco := camara.global_position - camara.global_basis.z * camara.distancia_objetivo()
	var antes := _p.en_pantalla(foco)
	var inicio := _p.en_pantalla(PUNTO_SUELO)
	_p.toque(0, inicio, true)
	_p.arrastre(0, inicio + Vector2(30, 0))
	_p.arrastre(0, inicio + Vector2(30, 40))
	assert_that(_p.en_pantalla(foco)).is_equal_approx(antes + Vector2(30, 40), Vector2.ONE)
	_p.toque(0, inicio + Vector2(30, 40), false)


func test_un_toque_despues_de_arrastrar_devuelve_la_vista() -> void:
	var inicio := _p.en_pantalla(PUNTO_SUELO)
	_p.toque(0, inicio, true)
	_p.arrastre(0, inicio + Vector2(80, 0))
	_p.toque(0, inicio + Vector2(80, 0), false)
	assert_bool(_p.camara.desvio().esta_volviendo()).is_false()
	_p.tocar(_p.en_pantalla(PUNTO_SUELO))
	assert_int(_p.recentrados).is_equal(1)
	assert_bool(_p.camara.desvio().esta_volviendo()).is_true()


func test_arrastrar_con_el_raton_aparta_la_vista() -> void:
	var inicio := _p.en_pantalla(PUNTO_SUELO)
	_p.clic(inicio, 0)
	# El movimiento emulado desde un toque no cuenta.
	_p.movimiento_raton(inicio + Vector2(40, 0), InputEvent.DEVICE_ID_EMULATION)
	assert_int(_p.arrastres.size()).is_equal(0)
	_p.movimiento_raton(inicio + Vector2(40, 0), 0)
	assert_int(_p.arrastres.size()).is_equal(1)
	assert_int(_p.cancelaciones).is_equal(1)
	_p.clic(inicio + Vector2(40, 0), 0, false)
	assert_int(_p.recentrados).is_equal(0)
	_p.clic(inicio, 0)
	_p.clic(inicio, 0, false)
	assert_int(_p.recentrados).is_equal(1)
