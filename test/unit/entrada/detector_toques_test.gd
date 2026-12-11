extends GdUnitTestSuite

const SIMPLE := DetectorToques.Tipo.SIMPLE
const DOBLE := DetectorToques.Tipo.DOBLE

var _detector: DetectorToques


func before_test() -> void:
	_detector = DetectorToques.new(0.3, 48.0)


func test_primer_toque_es_simple() -> void:
	assert_int(_detector.registrar_toque(Vector2(100, 100), 1.0)).is_equal(SIMPLE)


func test_doble_toque_dentro_de_ventana_y_distancia() -> void:
	_detector.registrar_toque(Vector2(100, 100), 1.0)
	assert_int(_detector.registrar_toque(Vector2(120, 110), 1.25)).is_equal(DOBLE)


func test_segundo_toque_fuera_de_tiempo_es_simple() -> void:
	_detector.registrar_toque(Vector2(100, 100), 1.0)
	assert_int(_detector.registrar_toque(Vector2(100, 100), 1.31)).is_equal(SIMPLE)


func test_segundo_toque_demasiado_lejos_es_simple() -> void:
	_detector.registrar_toque(Vector2(100, 100), 1.0)
	assert_int(_detector.registrar_toque(Vector2(160, 100), 1.1)).is_equal(SIMPLE)


func test_toque_lejano_abre_un_nuevo_doble_toque() -> void:
	_detector.registrar_toque(Vector2(100, 100), 1.0)
	_detector.registrar_toque(Vector2(400, 100), 1.1)
	assert_int(_detector.registrar_toque(Vector2(405, 100), 1.2)).is_equal(DOBLE)


func test_tres_toques_seguidos_son_simple_doble_simple() -> void:
	assert_int(_detector.registrar_toque(Vector2(100, 100), 1.0)).is_equal(SIMPLE)
	assert_int(_detector.registrar_toque(Vector2(100, 100), 1.1)).is_equal(DOBLE)
	assert_int(_detector.registrar_toque(Vector2(100, 100), 1.2)).is_equal(SIMPLE)


func test_reiniciar_olvida_el_toque_previo() -> void:
	_detector.registrar_toque(Vector2(100, 100), 1.0)
	_detector.reiniciar()
	assert_int(_detector.registrar_toque(Vector2(100, 100), 1.1)).is_equal(SIMPLE)
