extends GdUnitTestSuite
## El arrastre gira la vista alrededor de un pivote que va del infinito (t = 0,
## traslación) al foco (t = 1, órbita).

const INCLINACION_LEJOS := deg_to_rad(55.0)
const INCLINACION_CERCA := deg_to_rad(10.0)

var _ajustes: AjustesCamara
var _desvio: DesvioCamara


func before_test() -> void:
	_ajustes = AjustesCamara.new()
	_ajustes.multiplicador_arrastre_cercano = 1.0
	_ajustes.desvio_maximo = 30.0
	_ajustes.inclinacion_minima = -20.0
	_ajustes.inclinacion_maxima = 85.0
	_ajustes.desplazamiento_hombro = 0.0
	_desvio = DesvioCamara.new()


func test_lejos_el_arrastre_horizontal_traslada_sin_girar() -> void:
	# El mundo sigue al dedo hacia la derecha: la vista se va a la izquierda (-X).
	_desvio.arrastrar(Vector2(2, 0), 0.0, 0.0, INCLINACION_LEJOS, 25.0, _ajustes)
	assert_that(_desvio.foco).is_equal_approx(Vector3(-2, 0, 0), Vector3.ONE * 0.0001)
	assert_float(_desvio.giro).is_equal(0.0)
	assert_float(_desvio.inclinacion).is_equal(0.0)


func test_lejos_el_arrastre_vertical_traslada_sobre_el_suelo() -> void:
	# El mundo baja con el dedo: la vista avanza (-Z), más cuanto más rasante.
	_desvio.arrastrar(Vector2(0, 1), 0.0, 0.0, INCLINACION_LEJOS, 25.0, _ajustes)
	var esperado := Vector3(0, 0, -1.0 / sin(INCLINACION_LEJOS))
	assert_that(_desvio.foco).is_equal_approx(esperado, Vector3.ONE * 0.0001)
	assert_float(_desvio.inclinacion).is_equal(0.0)


func test_la_traslacion_sigue_el_yaw_de_la_vista() -> void:
	_desvio.arrastrar(Vector2(1, 0), 0.0, PI / 2.0, INCLINACION_LEJOS, 25.0, _ajustes)
	# Con la vista mirando al oeste (-X), su derecha es el norte (-Z).
	assert_that(_desvio.foco).is_equal_approx(Vector3(0, 0, 1), Vector3.ONE * 0.0001)


func test_cerca_el_arrastre_horizontal_gira_sin_trasladar_y_mira_a_la_derecha() -> void:
	_desvio.arrastrar(Vector2(1, 0), 1.0, 0.0, INCLINACION_CERCA, 3.0, _ajustes)
	assert_that(_desvio.foco).is_equal(Vector3.ZERO)
	assert_float(_desvio.giro).is_equal_approx(-1.0 / (3.0 * cos(INCLINACION_CERCA)), 0.0001)
	var frente := Vector3.FORWARD.rotated(Vector3.UP, _desvio.giro)
	assert_float(frente.x).is_greater(0.0)


func test_cerca_el_arrastre_vertical_cambia_la_inclinacion() -> void:
	_desvio.arrastrar(Vector2(0, 0.3), 1.0, 0.0, INCLINACION_CERCA, 3.0, _ajustes)
	assert_that(_desvio.foco).is_equal(Vector3.ZERO)
	# Arrastrar hacia abajo mira más desde arriba.
	assert_float(_desvio.inclinacion).is_equal_approx(0.1, 0.0001)


func test_en_medio_combina_traslacion_y_giro_segun_t() -> void:
	_desvio.arrastrar(Vector2(1, 0), 0.25, 0.0, INCLINACION_LEJOS, 10.0, _ajustes)
	assert_float(_desvio.foco.length()).is_equal_approx(0.75, 0.0001)
	var radio := 10.0 * cos(INCLINACION_LEJOS)
	assert_float(_desvio.giro).is_equal_approx(-0.25 / radio, 0.0001)


func test_la_camara_recorre_lo_mismo_con_cualquier_t() -> void:
	# Arco de longitud s: la cámara se desplaza s a su izquierda sea cual sea la curvatura.
	for t: float in [0.0, 0.3, 0.7, 1.0]:
		var desvio := DesvioCamara.new()
		var antes := _posicion_camara(desvio, 8.0)
		desvio.arrastrar(Vector2(0.01, 0), t, 0.0, INCLINACION_LEJOS, 8.0, _ajustes)
		var movimiento := _posicion_camara(desvio, 8.0) - antes
		assert_that(movimiento).is_equal_approx(Vector3(-0.01, 0, 0), Vector3.ONE * 0.0002)


func test_el_pivote_esta_delante_a_la_distancia_que_marca_t() -> void:
	# El pivote no se mueve respecto a la cámara: girar alrededor de él es rígido.
	var t := 0.4
	var distancia := 8.0
	var radio := distancia * cos(INCLINACION_LEJOS)
	var antes := _pose_camara(_desvio, distancia)
	var frente := Vector3.FORWARD
	var pivote := Vector3(antes.origin.x, 0, antes.origin.z) + frente * (radio / t)
	_desvio.arrastrar(Vector2(0.01, 0), t, 0.0, INCLINACION_LEJOS, distancia, _ajustes)
	var despues := _pose_camara(_desvio, distancia)
	var pivote_despues := Vector3(despues.origin.x, 0, despues.origin.z)
	pivote_despues += Vector3.FORWARD.rotated(Vector3.UP, _desvio.giro) * (radio / t)
	assert_that(pivote_despues).is_equal_approx(pivote, Vector3.ONE * 0.0005)


func test_la_inclinacion_no_pasa_de_sus_limites() -> void:
	_desvio.arrastrar(Vector2(0, 100), 1.0, 0.0, INCLINACION_CERCA, 3.0, _ajustes)
	assert_float(INCLINACION_CERCA + _desvio.inclinacion).is_equal_approx(deg_to_rad(85.0), 0.0001)
	_desvio.arrastrar(Vector2(0, -100), 1.0, 0.0, INCLINACION_CERCA, 3.0, _ajustes)
	assert_float(INCLINACION_CERCA + _desvio.inclinacion).is_equal_approx(deg_to_rad(-20.0), 0.0001)


func test_el_foco_no_se_aleja_mas_del_tope() -> void:
	_desvio.arrastrar(Vector2(100, 0), 0.0, 0.0, INCLINACION_LEJOS, 25.0, _ajustes)
	assert_float(_desvio.foco.length()).is_equal_approx(30.0, 0.0001)


func test_el_giro_se_queda_entre_menos_pi_y_pi() -> void:
	for i: int in 10:
		_desvio.arrastrar(Vector2(1, 0), 1.0, 0.0, INCLINACION_CERCA, 3.0, _ajustes)
	assert_float(absf(_desvio.giro)).is_less_equal(PI)


func test_el_multiplicador_solo_cuenta_cerca() -> void:
	_ajustes.multiplicador_arrastre_cercano = 2.0
	_desvio.arrastrar(Vector2(1, 0), 0.0, 0.0, INCLINACION_LEJOS, 25.0, _ajustes)
	assert_float(_desvio.foco.length()).is_equal_approx(1.0, 0.0001)
	var cerca := DesvioCamara.new()
	cerca.arrastrar(Vector2(1, 0), 1.0, 0.0, 0.0, 3.0, _ajustes)
	assert_float(cerca.giro).is_equal_approx(-2.0 / 3.0, 0.0001)


func test_acercar_apaga_el_foco_y_conserva_el_giro() -> void:
	_desvio.foco = Vector3(4, 0, 0)
	_desvio.giro = 0.2
	_desvio.atenuar(0.0, 0.5)
	assert_that(_desvio.foco).is_equal_approx(Vector3(2, 0, 0), Vector3.ONE * 0.0001)
	assert_float(_desvio.giro).is_equal(0.2)
	_desvio.atenuar(0.5, 1.0)
	assert_that(_desvio.foco).is_equal(Vector3.ZERO)


func test_alejar_apaga_giro_e_inclinacion_y_conserva_el_foco() -> void:
	_desvio.foco = Vector3(1, 0, 0)
	_desvio.giro = 0.4
	_desvio.inclinacion = -0.2
	_desvio.atenuar(1.0, 0.25)
	assert_float(_desvio.giro).is_equal_approx(0.1, 0.0001)
	assert_float(_desvio.inclinacion).is_equal_approx(-0.05, 0.0001)
	assert_that(_desvio.foco).is_equal(Vector3(1, 0, 0))
	_desvio.atenuar(0.25, 0.0)
	assert_float(_desvio.giro).is_equal(0.0)


func test_el_zoom_solo_apaga_no_recupera() -> void:
	_desvio.foco = Vector3(4, 0, 0)
	_desvio.atenuar(0.0, 0.5)
	_desvio.atenuar(0.5, 0.0)
	assert_that(_desvio.foco).is_equal_approx(Vector3(2, 0, 0), Vector3.ONE * 0.0001)


func test_sin_recentrar_el_desvio_se_mantiene() -> void:
	_desvio.foco = Vector3(4, 0, 0)
	_desvio.avanzar_vuelta(1.0, 0.3)
	assert_that(_desvio.foco).is_equal(Vector3(4, 0, 0))


func test_recentrar_vuelve_a_cero_con_su_constante_de_tiempo() -> void:
	_desvio.foco = Vector3(4, 0, 0)
	_desvio.giro = 0.5
	_desvio.recentrar()
	_desvio.avanzar_vuelta(0.3, 0.3)
	assert_that(_desvio.foco).is_equal_approx(Vector3(4 * exp(-1.0), 0, 0), Vector3.ONE * 0.0001)
	assert_float(_desvio.giro).is_equal_approx(0.5 * exp(-1.0), 0.0001)
	for i: int in 60:
		_desvio.avanzar_vuelta(0.1, 0.3)
	assert_bool(_desvio.es_nulo()).is_true()
	assert_bool(_desvio.esta_volviendo()).is_false()


func test_arrastrar_detiene_la_vuelta() -> void:
	_desvio.foco = Vector3(4, 0, 0)
	_desvio.recentrar()
	_desvio.arrastrar(Vector2(1, 0), 0.0, 0.0, INCLINACION_LEJOS, 25.0, _ajustes)
	assert_bool(_desvio.esta_volviendo()).is_false()
	_desvio.avanzar_vuelta(1.0, 0.3)
	assert_that(_desvio.foco).is_equal_approx(Vector3(3, 0, 0), Vector3.ONE * 0.0001)


## Pose de una cámara con foco en el origen, yaw 0 e inclinación lejana, más el desvío.
func _pose_camara(desvio: DesvioCamara, distancia: float) -> Transform3D:
	var base := Basis.from_euler(
		Vector3(-(INCLINACION_LEJOS + desvio.inclinacion), desvio.giro, 0.0)
	)
	return Transform3D(base, desvio.foco + base.z * distancia)


func _posicion_camara(desvio: DesvioCamara, distancia: float) -> Vector3:
	return _pose_camara(desvio, distancia).origin
