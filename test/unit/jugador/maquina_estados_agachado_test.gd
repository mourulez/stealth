extends GdUnitTestSuite
## Transiciones de postura de la tabla 3.5 de la spec: agacharse, levantarse y
## agacharse sola bajo techo bajo. Mismos dobles que [code]maquina_estados_test[/code].

const DESTINO := Vector3(5, 0, -5)

var _b: BancoFsm


func before_test() -> void:
	_b = BancoFsm.new(self)


func after_test() -> void:
	_b.liberar()


func test_agacharse_desde_reposo() -> void:
	_b.frame(BancoFsm.agacharse())
	assert_that(_b.estado()).is_equal(EstadoJugador.AGACHADO)
	assert_bool(_b.contexto.agachado_voluntario).is_true()
	assert_bool(_b.cuerpo.agachado).is_true()


func test_agacharse_mientras_corre_conserva_la_orden_a_velocidad_agachado() -> void:
	_b.frame(BancoFsm.doble_toque(DESTINO))
	_b.frame(BancoFsm.agacharse())
	assert_that(_b.estado()).is_equal(EstadoJugador.AGACHADO)
	assert_bool(_b.contexto.tiene_orden).is_true()
	_b.seguidor.restante = 10.0
	_b.frame()
	assert_float(_b.cuerpo.ultimo_movimiento().length()).is_equal_approx(
		_b.cuerpo.parametros.velocidad_agachado, 0.001
	)


func test_doble_toque_agachado_por_eleccion_cuenta_como_simple() -> void:
	_b.frame(BancoFsm.agacharse())
	_b.frame(BancoFsm.doble_toque(DESTINO))
	assert_that(_b.estado()).is_equal(EstadoJugador.AGACHADO)
	assert_that(_b.contexto.modo).is_equal(IntencionJugador.MODO_ANDAR)
	assert_that(_b.seguidor.destino).is_equal(DESTINO)


func test_levantarse_con_orden_vuelve_a_su_modo() -> void:
	_b.frame(BancoFsm.doble_toque(DESTINO))
	_b.frame(BancoFsm.agacharse())
	_b.frame(BancoFsm.agacharse())
	assert_that(_b.estado()).is_equal(EstadoJugador.CORRER)
	assert_bool(_b.cuerpo.agachado).is_false()


func test_levantarse_sin_orden_vuelve_a_reposo() -> void:
	_b.frame(BancoFsm.agacharse())
	_b.frame(BancoFsm.agacharse())
	assert_that(_b.estado()).is_equal(EstadoJugador.REPOSO)


func test_ruta_bajo_techo_bajo_se_agacha_sola() -> void:
	_b.frame(BancoFsm.doble_toque(DESTINO))
	_b.techo.techo_delante = true
	_b.frame()
	assert_that(_b.estado()).is_equal(EstadoJugador.AGACHADO)
	assert_bool(_b.contexto.agachado_voluntario).is_false()
	assert_that(_b.contexto.modo).is_equal(IntencionJugador.MODO_CORRER)


func test_al_salir_del_techo_bajo_recupera_el_modo_de_la_orden() -> void:
	_b.frame(BancoFsm.doble_toque(DESTINO))
	_b.techo.techo_delante = true
	_b.frame()
	_b.techo.techo_delante = false
	_b.frame()
	assert_that(_b.estado()).is_equal(EstadoJugador.CORRER)


func test_agachado_por_eleccion_sigue_agachado_al_salir_del_techo() -> void:
	_b.frame(BancoFsm.toque(DESTINO))
	_b.techo.techo_delante = true
	_b.frame()
	_b.frame(BancoFsm.agacharse())
	_b.techo.techo_delante = false
	_b.frames(3)
	assert_that(_b.estado()).is_equal(EstadoJugador.AGACHADO)
	assert_bool(_b.contexto.agachado_voluntario).is_true()
