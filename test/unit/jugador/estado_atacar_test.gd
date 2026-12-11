extends GdUnitTestSuite

var _b: BancoFsm


func before_test() -> void:
	_b = BancoFsm.new(self)


func after_test() -> void:
	_b.liberar()


func _frames_hasta(segundos: float) -> int:
	return ceili(segundos / BancoFsm.DELTA)


func test_no_se_desplaza_durante_el_ataque() -> void:
	_b.frame(BancoFsm.doble_toque(Vector3(5, 0, 0)))
	_b.cuerpo.movimientos.clear()
	_b.frame(BancoFsm.atacar())
	assert_int(_b.cuerpo.detenciones).is_greater_equal(1)
	_b.frame(BancoFsm.toque(Vector3(9, 0, 9)))
	_b.frames(3)
	for movimiento: Vector3 in _b.cuerpo.movimientos:
		assert_that(movimiento).is_equal(Vector3.ZERO)
	assert_that(_b.estado()).is_equal(EstadoJugador.ATACAR)


func test_golpea_una_vez_y_emite_ataco() -> void:
	var avisos: Array[int] = [0]
	_b.cuerpo.ataco.connect(func(_c: Array[Node3D]) -> void: avisos[0] += 1)
	_b.frame(BancoFsm.atacar())
	_b.frames(_frames_hasta(_b.cuerpo.parametros.duracion_ataque) + 2)
	assert_int(_b.cuerpo.golpes).is_equal(1)
	assert_int(avisos[0]).is_equal(1)


func test_al_terminar_vuelve_a_reposo() -> void:
	_b.frame(BancoFsm.toque(Vector3(5, 0, 0)))
	_b.frame(BancoFsm.atacar())
	_b.frames(_frames_hasta(_b.cuerpo.parametros.duracion_ataque))
	assert_that(_b.estado()).is_equal(EstadoJugador.REPOSO)


func test_dura_lo_que_dicen_los_parametros() -> void:
	_b.frame(BancoFsm.atacar())
	_b.frames(_frames_hasta(_b.cuerpo.parametros.duracion_ataque) - 2)
	assert_that(_b.estado()).is_equal(EstadoJugador.ATACAR)


func test_si_venia_agachado_vuelve_a_agachado() -> void:
	_b.frame(BancoFsm.agacharse())
	_b.frame(BancoFsm.atacar())
	_b.frames(_frames_hasta(_b.cuerpo.parametros.duracion_ataque))
	assert_that(_b.estado()).is_equal(EstadoJugador.AGACHADO)
	assert_bool(_b.contexto.agachado_voluntario).is_true()
