extends GdUnitTestSuite
## El conducto bajo del nivel real (techo a 1,3 m, colisiones de malla congelada
## de CSG) se cruza agachándose solo, venga de frente, en diagonal o corriendo.

const NIVEL := preload("res://features/niveles/prototipo/nivel_prototipo.tscn")
## Frames máximos para cruzar de la sala A a la sala B.
const MAXIMO := 900

var _e: EscenarioPrueba


func after_test() -> void:
	EscenarioPrueba.liberar(_e)


func _cruzar(inicio: Vector3, destino: Vector3, modo: StringName) -> void:
	_e = EscenarioPrueba.crear_en_nivel(NIVEL, inicio)
	add_child(_e)
	await _e.preparar()
	_e.ordenar(destino, modo)
	var objetivo := Vector2(destino.x, destino.z)
	var llego := await _e.esperar(
		func() -> bool: return _e.posicion_plana().distance_to(objetivo) < 0.3, MAXIMO
	)
	(
		assert_int(llego)
		. override_failure_message(
			(
				"No llegó: se quedó en %s (%s)"
				% [_e.jugador.global_position, _e.jugador.estado_actual()]
			)
		)
		. is_not_equal(-1)
	)


func test_cruza_de_frente_andando() -> void:
	await _cruzar(Vector3(5, 0, 4.6), Vector3(17, 0, 4.6), IntencionJugador.MODO_ANDAR)


func test_cruza_en_diagonal_andando() -> void:
	await _cruzar(Vector3(5, 0, 1.5), Vector3(17, 0, 8), IntencionJugador.MODO_ANDAR)


func test_cruza_en_diagonal_corriendo() -> void:
	await _cruzar(Vector3(5, 0, 8), Vector3(17, 0, 1.5), IntencionJugador.MODO_CORRER)


func test_cruza_de_vuelta_andando() -> void:
	await _cruzar(Vector3(17, 0, 8), Vector3(5, 0, 1.5), IntencionJugador.MODO_ANDAR)
