extends GdUnitTestSuite

const RUTA := "res://features/jugador/parametros_jugador.tres"


func test_el_tres_por_defecto_carga() -> void:
	assert_object(load(RUTA)).is_instanceof(ParametrosJugador)


func test_valores_coherentes() -> void:
	var p: ParametrosJugador = load(RUTA)
	assert_float(p.velocidad_andar).is_less(p.velocidad_correr)
	assert_float(p.velocidad_agachado).is_less(p.velocidad_andar)
	assert_float(p.ventana_doble_toque).is_greater(0.0)
	assert_float(p.distancia_doble_toque).is_greater(0.0)
	assert_float(p.umbral_arrastre).is_greater(0.0)
	assert_float(p.altura_capsula_agachado).is_less(p.altura_capsula)
	assert_float(p.radio_capsula * 2.0).is_less(p.altura_capsula_agachado)
	assert_float(p.momento_impacto).is_less(p.duracion_ataque)
	assert_float(p.referencia_andar).is_greater(0.0)
	assert_float(p.referencia_correr).is_greater(p.referencia_andar)
	assert_float(p.referencia_agachado).is_greater(0.0)


func test_alcanza_la_velocidad_maxima_en_menos_de_una_decima() -> void:
	var p: ParametrosJugador = load(RUTA)
	assert_float(p.velocidad_correr / p.aceleracion).is_less(0.1)


func test_mezcla_de_locomocion_por_velocidad() -> void:
	var p: ParametrosJugador = load(RUTA)
	assert_float(ControlAnimacionJugador.mezcla_locomocion(0.0, p)).is_equal(0.0)
	assert_float(ControlAnimacionJugador.mezcla_locomocion(p.velocidad_andar, p)).is_equal(0.5)
	assert_float(ControlAnimacionJugador.mezcla_locomocion(p.velocidad_correr, p)).is_equal(1.0)
	assert_float(ControlAnimacionJugador.mezcla_locomocion(99.0, p)).is_equal(1.0)


func test_parado_el_ritmo_es_el_original() -> void:
	var p: ParametrosJugador = load(RUTA)
	assert_float(ControlAnimacionJugador.ritmo_locomocion(0.0, p)).is_equal(1.0)
	assert_float(ControlAnimacionJugador.ritmo_agachado(0.0, p)).is_equal(1.0)


func test_a_la_velocidad_de_referencia_el_ritmo_es_el_original() -> void:
	var p := ParametrosJugador.new()
	p.referencia_andar = p.velocidad_andar
	p.referencia_correr = p.velocidad_correr
	p.referencia_agachado = p.velocidad_agachado
	assert_float(ControlAnimacionJugador.ritmo_locomocion(p.velocidad_andar, p)).is_equal(1.0)
	assert_float(ControlAnimacionJugador.ritmo_locomocion(p.velocidad_correr, p)).is_equal(1.0)
	assert_float(ControlAnimacionJugador.ritmo_agachado(p.velocidad_agachado, p)).is_equal(1.0)


func test_el_ritmo_es_proporcional_a_la_velocidad() -> void:
	var p: ParametrosJugador = load(RUTA)
	assert_float(ControlAnimacionJugador.ritmo_locomocion(p.velocidad_andar, p)).is_equal_approx(
		p.velocidad_andar / p.referencia_andar, 0.0001
	)
	assert_float(ControlAnimacionJugador.ritmo_locomocion(p.velocidad_correr, p)).is_equal_approx(
		p.velocidad_correr / p.referencia_correr, 0.0001
	)
	assert_float(ControlAnimacionJugador.ritmo_agachado(p.velocidad_agachado, p)).is_equal_approx(
		p.velocidad_agachado / p.referencia_agachado, 0.0001
	)


func test_el_ritmo_no_pasa_del_de_correr() -> void:
	var p: ParametrosJugador = load(RUTA)
	assert_float(ControlAnimacionJugador.ritmo_locomocion(99.0, p)).is_equal_approx(
		ControlAnimacionJugador.ritmo_locomocion(p.velocidad_correr, p), 0.0001
	)


## Sin saltos al acelerar o frenar. No tiene por qué crecer siempre: entre andar y
## correr pasa de un clip a otro con su propio ritmo natural.
func test_el_ritmo_es_continuo() -> void:
	var p: ParametrosJugador = load(RUTA)
	var paso := 0.01
	var anterior := ControlAnimacionJugador.ritmo_locomocion(0.0, p)
	var velocidad := paso
	while velocidad <= p.velocidad_correr:
		var ritmo := ControlAnimacionJugador.ritmo_locomocion(velocidad, p)
		assert_float(absf(ritmo - anterior)).is_less(0.05)
		anterior = ritmo
		velocidad += paso


func test_frenada_no_baja_de_la_minima_ni_pasa_de_la_maxima() -> void:
	assert_float(EstadoJugador.velocidad_con_frenada(5.5, 10.0, 0.6, 0.6)).is_equal(5.5)
	assert_float(EstadoJugador.velocidad_con_frenada(5.5, 0.0, 0.6, 0.6)).is_equal(0.6)
	assert_float(EstadoJugador.velocidad_con_frenada(5.5, 0.3, 0.6, 0.6)).is_equal_approx(
		2.75, 0.0001
	)
