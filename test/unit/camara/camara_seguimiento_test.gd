extends GdUnitTestSuite

var _ajustes: AjustesCamara


func before_test() -> void:
	_ajustes = AjustesCamara.new()
	_ajustes.fov = 30.0
	_ajustes.inclinacion = 55.0
	_ajustes.giro = 0.0
	_ajustes.altura_foco = 1.0
	_ajustes.fraccion_adelanto = 0.25
	_ajustes.adelanto_maximo = 4.0
	_ajustes.distancia_minima = 3.0
	_ajustes.distancia_transicion = 15.0
	_ajustes.distancia_maxima = 40.0
	_ajustes.fov_cercano = 50.0
	_ajustes.inclinacion_cercana = 10.0
	_ajustes.altura_foco_cercana = 1.5
	_ajustes.desplazamiento_hombro = 0.6


## Posición de la cámara para el objetivo en [param posicion] con yaw fijo, como la
## calcula la cámara sin suavizado.
func _posicion(posicion: Vector3, destino: Variant, distancia: float) -> Vector3:
	var t := CamaraSeguimiento.transicion(distancia, _ajustes)
	var foco := CamaraSeguimiento.calcular_foco(posicion, destino, t, _ajustes)
	var giro := CamaraSeguimiento.giro_deseado(0.0, t, _ajustes)
	return CamaraSeguimiento.calcular_pose(foco, distancia, giro, _ajustes).origin


func test_lejos_camara_detras_y_encima_con_angulo_fijo() -> void:
	var posicion := _posicion(Vector3(2, 0, 3), null, 25.0)
	var foco := Vector3(2, 1, 3)
	assert_float(posicion.distance_to(foco)).is_equal_approx(25.0, 0.001)
	assert_float(posicion.x).is_equal_approx(2.0, 0.001)
	assert_float(posicion.y - foco.y).is_equal_approx(25.0 * sin(deg_to_rad(55.0)), 0.001)
	assert_float(posicion.z - foco.z).is_equal_approx(25.0 * cos(deg_to_rad(55.0)), 0.001)


func test_lejos_la_camara_mira_al_foco() -> void:
	var foco := Vector3(4, 1, -2)
	var pose := CamaraSeguimiento.calcular_pose(foco, 25.0, 0.0, _ajustes)
	var hacia_foco := (foco - pose.origin).normalized()
	assert_that(-pose.basis.z).is_equal_approx(hacia_foco, Vector3.ONE * 0.0001)


func test_adelanta_la_vista_hacia_el_destino() -> void:
	var sin_destino := _posicion(Vector3.ZERO, null, 25.0)
	var con_destino := _posicion(Vector3.ZERO, Vector3(8, 0, 0), 25.0)
	assert_that(con_destino - sin_destino).is_equal_approx(Vector3(2, 0, 0), Vector3.ONE * 0.001)


func test_el_adelanto_tiene_tope() -> void:
	var sin_destino := _posicion(Vector3.ZERO, null, 25.0)
	var con_destino := _posicion(Vector3.ZERO, Vector3(0, 5, -100), 25.0)
	assert_that(con_destino - sin_destino).is_equal_approx(Vector3(0, 0, -4), Vector3.ONE * 0.001)


func test_el_adelanto_se_apaga_en_la_vista_cercana() -> void:
	var sin_destino := CamaraSeguimiento.calcular_foco(Vector3.ZERO, null, 1.0, _ajustes)
	var con_destino := CamaraSeguimiento.calcular_foco(
		Vector3.ZERO, Vector3(8, 0, 0), 1.0, _ajustes
	)
	assert_that(con_destino).is_equal_approx(sin_destino, Vector3.ONE * 0.0001)


func test_zoom_limitado_a_sus_extremos() -> void:
	assert_float(CamaraSeguimiento.limitar_distancia(1.0, _ajustes)).is_equal(3.0)
	assert_float(CamaraSeguimiento.limitar_distancia(100.0, _ajustes)).is_equal(40.0)
	assert_float(CamaraSeguimiento.limitar_distancia(20.0, _ajustes)).is_equal(20.0)


func test_por_encima_de_la_transicion_el_angulo_no_depende_del_zoom_ni_del_objetivo() -> void:
	var cerca := _posicion(Vector3(7, 0, 1), null, 15.0)
	var lejos := _posicion(Vector3(-3, 0, 9), null, 40.0)
	var dir_cerca := (cerca - Vector3(7, 1, 1)).normalized()
	var dir_lejos := (lejos - Vector3(-3, 1, 9)).normalized()
	assert_that(dir_cerca).is_equal_approx(dir_lejos, Vector3.ONE * 0.0001)


func test_transicion_en_los_extremos_y_monotona() -> void:
	assert_float(CamaraSeguimiento.transicion(40.0, _ajustes)).is_equal(0.0)
	assert_float(CamaraSeguimiento.transicion(15.0, _ajustes)).is_equal_approx(0.0, 0.0001)
	assert_float(CamaraSeguimiento.transicion(3.0, _ajustes)).is_equal_approx(1.0, 0.0001)
	var anterior := 0.0
	var distancia := 15.0
	while distancia > 3.0:
		var t := CamaraSeguimiento.transicion(distancia, _ajustes)
		assert_float(t).is_greater_equal(anterior)
		anterior = t
		distancia *= 0.9


func test_el_objetivo_crece_en_pantalla_durante_toda_la_transicion() -> void:
	# Tamaño aparente ∝ 1 / (distancia · tan(fov / 2)): el producto debe bajar siempre.
	var anterior := INF
	var distancia := 15.0
	while distancia > 3.0:
		var t := CamaraSeguimiento.transicion(distancia, _ajustes)
		var encuadre := distancia * tan(deg_to_rad(CamaraSeguimiento.fov_para(t, _ajustes)) * 0.5)
		assert_float(encuadre).is_less(anterior)
		anterior = encuadre
		distancia *= 0.9


func test_vista_cercana_baja_y_abre_el_fov() -> void:
	var pose := CamaraSeguimiento.calcular_pose(Vector3.ZERO, 3.0, 0.0, _ajustes)
	var inclinacion := rad_to_deg(asin(pose.basis.z.y))
	assert_float(inclinacion).is_equal_approx(10.0, 0.001)
	assert_float(CamaraSeguimiento.fov_para(1.0, _ajustes)).is_equal(50.0)
	assert_float(CamaraSeguimiento.fov_para(0.0, _ajustes)).is_equal(30.0)


func test_vista_cercana_sobre_el_hombro_derecho_y_detras_del_objetivo() -> void:
	# Objetivo mirando al este (+X): su frente -Z girado -90°.
	var giro_objetivo := -PI / 2.0
	var frente := (Vector3.FORWARD).rotated(Vector3.UP, giro_objetivo)
	assert_that(frente).is_equal_approx(Vector3.RIGHT, Vector3.ONE * 0.0001)
	var giro := CamaraSeguimiento.giro_deseado(giro_objetivo, 1.0, _ajustes)
	var foco := CamaraSeguimiento.calcular_foco(Vector3.ZERO, null, 1.0, _ajustes)
	var pose := CamaraSeguimiento.calcular_pose(foco, 3.0, giro, _ajustes)
	# Detrás: al oeste del objetivo, mirando hacia donde mira el objetivo.
	assert_float(pose.origin.x).is_less(-2.5)
	assert_float((-pose.basis.z).dot(frente)).is_greater(0.95)
	# Hombro derecho del objetivo (al sur si mira al este), con el desplazamiento.
	var derecha_objetivo := frente.cross(Vector3.UP)
	assert_float(pose.origin.dot(derecha_objetivo)).is_equal_approx(0.6, 0.001)
	assert_float(foco.y).is_equal_approx(1.5, 0.0001)


func test_giro_deseado_pasa_del_fijo_a_la_espalda() -> void:
	_ajustes.giro = 30.0
	var giro_objetivo := deg_to_rad(100.0)
	assert_float(CamaraSeguimiento.giro_deseado(giro_objetivo, 0.0, _ajustes)).is_equal_approx(
		deg_to_rad(30.0), 0.0001
	)
	assert_float(CamaraSeguimiento.giro_deseado(giro_objetivo, 1.0, _ajustes)).is_equal_approx(
		giro_objetivo, 0.0001
	)
	assert_float(CamaraSeguimiento.giro_deseado(giro_objetivo, 0.5, _ajustes)).is_equal_approx(
		deg_to_rad(65.0), 0.0001
	)


func test_giro_fijo_rota_la_vista_lejana() -> void:
	_ajustes.giro = 90.0
	var pose := CamaraSeguimiento.calcular_pose(
		Vector3.ZERO, 25.0, CamaraSeguimiento.giro_deseado(0.0, 0.0, _ajustes), _ajustes
	)
	var direccion := pose.origin.normalized()
	assert_float(direccion.z).is_equal_approx(0.0, 0.0001)
	assert_float(direccion.x).is_equal_approx(cos(deg_to_rad(55.0)), 0.0001)


func test_fraccion_libre_acorta_el_trayecto_desde_el_foco() -> void:
	var foco := Vector3(1, 1.5, 1)
	var completa := CamaraSeguimiento.calcular_pose(foco, 3.0, 0.0, _ajustes)
	var corta := CamaraSeguimiento.calcular_pose(foco, 3.0, 0.0, _ajustes, 0.25)
	assert_that(corta.origin - foco).is_equal_approx(
		(completa.origin - foco) * 0.25, Vector3.ONE * 0.0001
	)


func test_la_colision_pesa_segun_la_transicion() -> void:
	assert_float(CamaraSeguimiento.ponderar_fraccion_libre(0.2, 0.0)).is_equal(1.0)
	assert_float(CamaraSeguimiento.ponderar_fraccion_libre(0.2, 1.0)).is_equal_approx(0.2, 0.0001)


func test_se_acerca_al_instante_y_se_aleja_suavizado() -> void:
	assert_float(CamaraSeguimiento.seguir_fraccion_libre(1.0, 0.3, 0.016, 0.3)).is_equal(0.3)
	var alejandose := CamaraSeguimiento.seguir_fraccion_libre(0.3, 1.0, 0.016, 0.3)
	assert_float(alejandose).is_greater(0.3)
	assert_float(alejandose).is_less(0.4)


func test_aplicar_zoom_respeta_los_limites() -> void:
	var camara: CamaraSeguimiento = auto_free(CamaraSeguimiento.new())
	camara.ajustes = _ajustes
	camara.aplicar_zoom(0.01)
	assert_float(camara.distancia_objetivo()).is_equal(3.0)
	camara.aplicar_zoom(1000.0)
	assert_float(camara.distancia_objetivo()).is_equal(40.0)


func test_metros_por_pixel_en_el_plano_del_foco() -> void:
	# Con 90° de FOV vertical, el alto de la pantalla abarca 2 · distancia.
	assert_float(CamaraSeguimiento.metros_por_pixel(10.0, 90.0, 400.0)).is_equal_approx(
		0.05, 0.00001
	)
	assert_float(CamaraSeguimiento.metros_por_pixel(10.0, 90.0, 0.0)).is_equal(0.0)


func test_el_desvio_de_inclinacion_orbita_alrededor_del_foco() -> void:
	var foco := Vector3(1, 1.5, 1)
	var desvio := deg_to_rad(20.0)
	var pose := CamaraSeguimiento.calcular_pose(foco, 3.0, 0.0, _ajustes, 1.0, desvio)
	assert_float(rad_to_deg(asin(pose.basis.z.y))).is_equal_approx(30.0, 0.001)
	_ajustes.desplazamiento_hombro = 0.0
	var sin_hombro := CamaraSeguimiento.calcular_pose(foco, 3.0, 0.0, _ajustes, 1.0, desvio)
	assert_float(sin_hombro.origin.distance_to(foco)).is_equal_approx(3.0, 0.0001)
	var hacia_foco := (foco - sin_hombro.origin).normalized()
	assert_that(-sin_hombro.basis.z).is_equal_approx(hacia_foco, Vector3.ONE * 0.0001)
