extends GdUnitTestSuite

var _b: BancoFsm


func before_test() -> void:
	_b = BancoFsm.new(self)
	_b.frame(BancoFsm.agacharse())


func after_test() -> void:
	_b.liberar()


func test_no_se_levanta_si_hay_techo() -> void:
	_b.techo.techo_encima = true
	_b.frame(BancoFsm.agacharse())
	assert_that(_b.estado()).is_equal(EstadoJugador.AGACHADO)
	assert_bool(_b.cuerpo.agachado).is_true()


func test_se_levanta_si_cabe() -> void:
	_b.frame(BancoFsm.agacharse())
	assert_that(_b.estado()).is_equal(EstadoJugador.REPOSO)
	assert_bool(_b.cuerpo.agachado).is_false()


func test_bajo_techo_pulsar_agachar_no_lo_saca_de_agachado_voluntario() -> void:
	_b.techo.techo_encima = true
	_b.frame(BancoFsm.agacharse())
	_b.frame(BancoFsm.agacharse())
	assert_bool(_b.contexto.agachado_voluntario).is_true()


func test_no_corre_agachado() -> void:
	_b.frame(BancoFsm.doble_toque(Vector3(0, 0, -10)))
	_b.seguidor.restante = 10.0
	_b.frames(2)
	assert_float(_b.cuerpo.ultimo_movimiento().length()).is_equal_approx(
		_b.cuerpo.parametros.velocidad_agachado, 0.001
	)


func test_al_llegar_queda_agachado_quieto() -> void:
	_b.frame(BancoFsm.toque(Vector3(0, 0, -10)))
	_b.seguidor.llegado = true
	_b.frame()
	assert_that(_b.estado()).is_equal(EstadoJugador.AGACHADO)
	assert_bool(_b.contexto.tiene_orden).is_false()
