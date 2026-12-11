extends GdUnitTestSuite

var _ajustes: AjustesCamara


func before_test() -> void:
	_ajustes = AjustesCamara.new()
	_ajustes.inclinacion = 55.0
	_ajustes.giro = 0.0
	_ajustes.altura_foco = 1.0
	_ajustes.fraccion_adelanto = 0.25
	_ajustes.adelanto_maximo = 4.0
	_ajustes.distancia_minima = 15.0
	_ajustes.distancia_maxima = 40.0


func test_objetivo_quieto_camara_detras_y_encima() -> void:
	var posicion := CamaraSeguimiento.calcular_posicion_deseada(
		Vector3(2, 0, 3), null, 25.0, _ajustes
	)
	var foco := Vector3(2, 1, 3)
	assert_float(posicion.distance_to(foco)).is_equal_approx(25.0, 0.001)
	assert_float(posicion.x).is_equal_approx(2.0, 0.001)
	assert_float(posicion.y - foco.y).is_equal_approx(25.0 * sin(deg_to_rad(55.0)), 0.001)
	assert_float(posicion.z - foco.z).is_equal_approx(25.0 * cos(deg_to_rad(55.0)), 0.001)


func test_adelanta_la_vista_hacia_el_destino() -> void:
	var sin_destino := CamaraSeguimiento.calcular_posicion_deseada(
		Vector3.ZERO, null, 25.0, _ajustes
	)
	var con_destino := CamaraSeguimiento.calcular_posicion_deseada(
		Vector3.ZERO, Vector3(8, 0, 0), 25.0, _ajustes
	)
	assert_that(con_destino - sin_destino).is_equal_approx(Vector3(2, 0, 0), Vector3.ONE * 0.001)


func test_el_adelanto_tiene_tope() -> void:
	var sin_destino := CamaraSeguimiento.calcular_posicion_deseada(
		Vector3.ZERO, null, 25.0, _ajustes
	)
	var con_destino := CamaraSeguimiento.calcular_posicion_deseada(
		Vector3.ZERO, Vector3(0, 5, -100), 25.0, _ajustes
	)
	assert_that(con_destino - sin_destino).is_equal_approx(Vector3(0, 0, -4), Vector3.ONE * 0.001)


func test_zoom_limitado_a_sus_extremos() -> void:
	assert_float(CamaraSeguimiento.limitar_distancia(5.0, _ajustes)).is_equal(15.0)
	assert_float(CamaraSeguimiento.limitar_distancia(100.0, _ajustes)).is_equal(40.0)
	assert_float(CamaraSeguimiento.limitar_distancia(20.0, _ajustes)).is_equal(20.0)


func test_el_angulo_no_depende_del_zoom_ni_del_objetivo() -> void:
	var cerca := CamaraSeguimiento.calcular_posicion_deseada(Vector3(7, 0, 1), null, 15.0, _ajustes)
	var lejos := CamaraSeguimiento.calcular_posicion_deseada(
		Vector3(-3, 0, 9), null, 40.0, _ajustes
	)
	var dir_cerca := (cerca - Vector3(7, 1, 1)).normalized()
	var dir_lejos := (lejos - Vector3(-3, 1, 9)).normalized()
	assert_that(dir_cerca).is_equal_approx(dir_lejos, Vector3.ONE * 0.0001)


func test_giro_fijo_rota_la_direccion() -> void:
	_ajustes.giro = 90.0
	var direccion := CamaraSeguimiento.direccion_hacia_camara(_ajustes)
	assert_float(direccion.z).is_equal_approx(0.0, 0.0001)
	assert_float(direccion.x).is_equal_approx(cos(deg_to_rad(55.0)), 0.0001)


func test_aplicar_zoom_respeta_los_limites() -> void:
	var camara: CamaraSeguimiento = auto_free(CamaraSeguimiento.new())
	camara.ajustes = _ajustes
	camara.aplicar_zoom(0.01)
	assert_float(camara.distancia_objetivo()).is_equal(15.0)
	camara.aplicar_zoom(1000.0)
	assert_float(camara.distancia_objetivo()).is_equal(40.0)
