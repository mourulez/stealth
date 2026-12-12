extends GdUnitTestSuite

var _clasificador: ClasificadorArrastre


func before_test() -> void:
	_clasificador = ClasificadorArrastre.new(10.0)


func test_pulsar_y_soltar_sin_moverse_es_toque() -> void:
	_clasificador.empezar(Vector2(100, 100))
	assert_bool(_clasificador.terminar()).is_true()


func test_moverse_dentro_del_umbral_sigue_siendo_toque() -> void:
	_clasificador.empezar(Vector2(100, 100))
	assert_that(_clasificador.mover(Vector2(106, 108))).is_equal(Vector2.ZERO)
	assert_bool(_clasificador.es_arrastre()).is_false()
	assert_bool(_clasificador.terminar()).is_true()


func test_al_superar_el_umbral_es_arrastre_y_da_todo_lo_recorrido() -> void:
	_clasificador.empezar(Vector2(100, 100))
	_clasificador.mover(Vector2(105, 100))
	assert_that(_clasificador.mover(Vector2(112, 103))).is_equal(Vector2(12, 3))
	assert_bool(_clasificador.es_arrastre()).is_true()


func test_despues_da_cada_incremento() -> void:
	_clasificador.empezar(Vector2(100, 100))
	_clasificador.mover(Vector2(120, 100))
	assert_that(_clasificador.mover(Vector2(125, 90))).is_equal(Vector2(5, -10))
	assert_that(_clasificador.mover(Vector2(125, 90))).is_equal(Vector2.ZERO)


func test_un_arrastre_al_soltar_no_es_toque() -> void:
	_clasificador.empezar(Vector2(100, 100))
	_clasificador.mover(Vector2(150, 100))
	assert_bool(_clasificador.terminar()).is_false()
	assert_int(_clasificador.estado()).is_equal(ClasificadorArrastre.Estado.INACTIVO)


func test_volver_dentro_del_umbral_no_deshace_el_arrastre() -> void:
	_clasificador.empezar(Vector2(100, 100))
	_clasificador.mover(Vector2(130, 100))
	assert_that(_clasificador.mover(Vector2(101, 100))).is_equal(Vector2(-29, 0))
	assert_bool(_clasificador.es_arrastre()).is_true()


func test_anulado_no_arrastra_ni_es_toque() -> void:
	_clasificador.empezar(Vector2(100, 100))
	_clasificador.anular()
	assert_that(_clasificador.mover(Vector2(200, 100))).is_equal(Vector2.ZERO)
	assert_bool(_clasificador.terminar()).is_false()


func test_anular_un_arrastre_lo_detiene() -> void:
	_clasificador.empezar(Vector2(100, 100))
	_clasificador.mover(Vector2(150, 100))
	_clasificador.anular()
	assert_that(_clasificador.mover(Vector2(170, 100))).is_equal(Vector2.ZERO)


func test_sin_pulsar_moverse_no_hace_nada() -> void:
	assert_that(_clasificador.mover(Vector2(500, 500))).is_equal(Vector2.ZERO)
	assert_bool(_clasificador.terminar()).is_false()
