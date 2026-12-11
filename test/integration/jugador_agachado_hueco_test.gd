extends GdUnitTestSuite
## Hueco con techo a 1,3 m (más bajo que la cápsula de pie, 1,8 m): el jugador
## lo cruza agachándose solo y se levanta solo al salir. Los casos [code]_malla[/code]
## repiten el escenario con obstáculos de caras de una sola cara, como el nivel
## congelado (CSG), donde la detección del techo no puede suponer volúmenes macizos.

const ALTO_HUECO := 1.3
## Túnel a lo largo de Z entre z = -1 y z = 1, de 1,2 m de ancho; muros a los lados.
const TECHO := AABB(Vector3(-0.6, ALTO_HUECO, -1), Vector3(1.2, 3.0 - ALTO_HUECO, 2))
const MURO_OESTE := AABB(Vector3(-6, 0, -1), Vector3(5.4, 3, 2))
const MURO_ESTE := AABB(Vector3(0.6, 0, -1), Vector3(5.4, 3, 2))
const INICIO := Vector3(0, 0, 4)
const DESTINO := Vector3(0, 0, -4)

var _e: EscenarioPrueba


func after_test() -> void:
	EscenarioPrueba.liberar(_e)


## Monta el túnel con obstáculos de [param forma].
func _montar(forma: EscenarioPrueba.FormaObstaculo = EscenarioPrueba.FormaObstaculo.CAJA) -> void:
	var obstaculos: Array[AABB] = [TECHO, MURO_OESTE, MURO_ESTE]
	_e = EscenarioPrueba.crear(obstaculos, INICIO, 30.0, forma)
	add_child(_e)
	await _e.preparar()


func _bajo_el_techo() -> bool:
	return absf(_e.jugador.global_position.z) < 0.9


## Avanza hasta que el jugador sale del túnel por el otro lado; registra el estado
## y la velocidad máxima bajo el techo y después.
func _cruzar(maximo: int = 900) -> Dictionary:
	var datos := {"agachado_bajo_techo": true, "max_bajo_techo": 0.0, "max_despues": 0.0}
	for i: int in maximo:
		await _e.frames(1)
		var velocidad := _e.jugador.velocidad_horizontal()
		if _bajo_el_techo():
			datos["agachado_bajo_techo"] = (
				datos["agachado_bajo_techo"] and _e.jugador.esta_agachado()
			)
			datos["max_bajo_techo"] = maxf(datos["max_bajo_techo"], velocidad)
		elif _e.jugador.global_position.z < -1.5:
			datos["max_despues"] = maxf(datos["max_despues"], velocidad)
		if (
			_e.jugador.estado_actual() in [EstadoJugador.REPOSO, EstadoJugador.AGACHADO]
			and not _e.jugador.velocidad_horizontal() > 0.0
			and i > 30
		):
			break
	return datos


func test_cruza_agachandose_solo_y_se_levanta_al_salir() -> void:
	await _montar()
	await _comprobar_cruza_agachandose_solo()


func test_cruza_agachandose_solo_y_se_levanta_al_salir_malla() -> void:
	await _montar(EscenarioPrueba.FormaObstaculo.MALLA)
	await _comprobar_cruza_agachandose_solo()


func _comprobar_cruza_agachandose_solo() -> void:
	_e.ordenar(DESTINO)
	var datos: Dictionary = await _cruzar()
	assert_bool(datos["agachado_bajo_techo"]).is_true()
	assert_float(_e.posicion_plana().distance_to(Vector2(DESTINO.x, DESTINO.z))).is_less(0.3)
	assert_that(_e.jugador.estado_actual()).is_equal(EstadoJugador.REPOSO)
	assert_bool(_e.jugador.esta_agachado()).is_false()


func test_agachado_por_eleccion_sigue_agachado_al_salir() -> void:
	await _montar()
	_e.pulsar(EntradaJugador.ACCION_AGACHARSE)
	await _e.frames(1)
	_e.ordenar(DESTINO)
	await _cruzar()
	assert_float(_e.posicion_plana().distance_to(Vector2(DESTINO.x, DESTINO.z))).is_less(0.3)
	assert_that(_e.jugador.estado_actual()).is_equal(EstadoJugador.AGACHADO)
	assert_bool(_e.jugador.esta_agachado()).is_true()


func test_corriendo_va_a_velocidad_de_agachado_bajo_el_techo_y_de_correr_al_salir() -> void:
	await _montar()
	await _comprobar_corriendo()


func test_corriendo_va_a_velocidad_de_agachado_bajo_el_techo_y_de_correr_al_salir_malla() -> void:
	await _montar(EscenarioPrueba.FormaObstaculo.MALLA)
	await _comprobar_corriendo()


func _comprobar_corriendo() -> void:
	_e.ordenar(Vector3(0, 0, -10), IntencionJugador.MODO_CORRER)
	var datos: Dictionary = await _cruzar()
	var parametros := _e.jugador.parametros
	assert_float(datos["max_bajo_techo"]).is_less_equal(parametros.velocidad_agachado + 0.01)
	assert_float(datos["max_despues"]).is_greater(parametros.velocidad_andar)


func test_no_se_puede_levantar_debajo_del_techo() -> void:
	await _montar()
	await _comprobar_no_se_levanta_debajo()


func test_no_se_puede_levantar_debajo_del_techo_malla() -> void:
	await _montar(EscenarioPrueba.FormaObstaculo.MALLA)
	await _comprobar_no_se_levanta_debajo()


func _comprobar_no_se_levanta_debajo() -> void:
	_e.ordenar(Vector3(0, 0, 0))
	var llego := await _e.esperar(
		func() -> bool: return _bajo_el_techo() and _e.jugador.velocidad_horizontal() == 0.0
	)
	assert_int(llego).is_not_equal(-1)
	assert_that(_e.jugador.estado_actual()).is_equal(EstadoJugador.AGACHADO)
	# Primera pulsación: pasa a agachado voluntario. Segunda: intenta levantarse.
	_e.pulsar(EntradaJugador.ACCION_AGACHARSE)
	await _e.frames(2)
	_e.pulsar(EntradaJugador.ACCION_AGACHARSE)
	await _e.frames(2)
	assert_that(_e.jugador.estado_actual()).is_equal(EstadoJugador.AGACHADO)
	assert_bool(_e.jugador.esta_agachado()).is_true()
