extends GdUnitTestSuite
## El jugador real sobre un navmesh horneado: rodea obstáculos, anda o corre según
## la orden, se para al llegar y obedece una orden nueva al instante.

## Muro entre el inicio (z = 4) y el destino (z = -4).
const MURO := AABB(Vector3(-3, 0, -0.25), Vector3(6, 2, 0.5))
const INICIO := Vector3(0, 0, 4)
const DESTINO := Vector3(0, 0, -4)

var _e: EscenarioPrueba


func before_test() -> void:
	var obstaculos: Array[AABB] = [MURO]
	_e = EscenarioPrueba.crear(obstaculos, INICIO)
	add_child(_e)
	await _e.preparar()


func after_test() -> void:
	EscenarioPrueba.liberar(_e)


func _dentro_del_muro(posicion: Vector3, radio: float) -> bool:
	return (
		absf(posicion.x) < MURO.end.x + radio * 0.5 and absf(posicion.z) < MURO.end.z + radio * 0.5
	)


func test_andar_rodea_el_obstaculo_y_se_para_en_el_destino() -> void:
	_e.ordenar(DESTINO)
	var velocidad_maxima := 0.0
	var max_x := 0.0
	var atraveso := false
	for i: int in 600:
		await _e.frames(1)
		var posicion := _e.jugador.global_position
		velocidad_maxima = maxf(velocidad_maxima, _e.jugador.velocidad_horizontal())
		max_x = maxf(max_x, absf(posicion.x))
		atraveso = atraveso or _dentro_del_muro(posicion, 0.35)
		if _e.jugador.estado_actual() == EstadoJugador.REPOSO and i > 5:
			break
	assert_that(_e.jugador.estado_actual()).is_equal(EstadoJugador.REPOSO)
	assert_float(_e.posicion_plana().distance_to(Vector2(DESTINO.x, DESTINO.z))).is_less(0.3)
	assert_bool(atraveso).override_failure_message("Atravesó el muro").is_false()
	assert_float(max_x).is_greater(MURO.end.x)
	var andar := _e.jugador.parametros.velocidad_andar
	assert_float(velocidad_maxima).is_between(andar * 0.95, andar * 1.01)


func test_correr_va_a_velocidad_de_correr() -> void:
	_e.ordenar(DESTINO, IntencionJugador.MODO_CORRER)
	var velocidad_maxima := 0.0
	for i: int in 120:
		await _e.frames(1)
		velocidad_maxima = maxf(velocidad_maxima, _e.jugador.velocidad_horizontal())
	var correr := _e.jugador.parametros.velocidad_correr
	assert_float(velocidad_maxima).is_between(correr * 0.95, correr * 1.01)


func test_arranca_en_el_mismo_frame_y_llega_a_maxima_en_menos_de_una_decima() -> void:
	_e.ordenar(Vector3(8, 0, 4), IntencionJugador.MODO_CORRER)
	await _e.frames(1)
	assert_float(_e.jugador.velocidad_horizontal()).is_greater(0.0)
	var correr := _e.jugador.parametros.velocidad_correr
	var frames := await _e.esperar(
		func() -> bool: return _e.jugador.velocidad_horizontal() >= correr * 0.99, 30
	)
	# Contando el frame de la orden, frames físicos (delta fijo de 1/60 s) hasta la máxima.
	assert_float((frames + 1) / float(Engine.physics_ticks_per_second)).is_less_equal(0.1)


func test_orden_nueva_a_mitad_de_camino_cambia_de_rumbo() -> void:
	_e.ordenar(Vector3(8, 0, 4), IntencionJugador.MODO_CORRER)
	await _e.frames(20)
	assert_float(_e.jugador.velocity.x).is_greater(0.0)
	_e.ordenar(Vector3(-8, 0, 4), IntencionJugador.MODO_CORRER)
	await _e.frames(1)
	var parametros := _e.jugador.parametros
	# En el mismo frame ya frena con la deceleración (no con la aceleración).
	var frenada := parametros.deceleracion / Engine.physics_ticks_per_second
	assert_float(_e.jugador.velocity.x).is_less_equal(parametros.velocidad_correr - frenada + 0.01)
	await _e.frames(8)
	assert_float(_e.jugador.velocity.x).is_less(0.0)
