extends GdUnitTestSuite
## Transiciones de la tabla 3.5 de la spec, con dobles de cuerpo, ruta, techo y animación.

const DESTINO := Vector3(5, 0, -5)
const OTRO := Vector3(-3, 0, 2)

var _b: BancoFsm


func before_test() -> void:
	_b = BancoFsm.new(self)


func after_test() -> void:
	_b.liberar()


func test_empieza_en_reposo() -> void:
	assert_that(_b.estado()).is_equal(EstadoJugador.REPOSO)


func test_toque_simple_en_reposo_anda_hacia_el_punto() -> void:
	_b.frame(BancoFsm.toque(DESTINO))
	assert_that(_b.estado()).is_equal(EstadoJugador.ANDAR)
	assert_that(_b.seguidor.destino).is_equal(DESTINO)
	assert_that(_b.contexto.modo).is_equal(IntencionJugador.MODO_ANDAR)


func test_doble_toque_en_reposo_corre_hacia_el_punto() -> void:
	_b.frame(BancoFsm.doble_toque(DESTINO))
	assert_that(_b.estado()).is_equal(EstadoJugador.CORRER)


func test_la_orden_se_obedece_en_el_mismo_frame() -> void:
	_b.seguidor.direccion = Vector3.FORWARD
	_b.frame(BancoFsm.toque(DESTINO))
	assert_that(_b.cuerpo.ultimo_movimiento().length()).is_greater(0.0)
	assert_that(_b.cuerpo.ultimo_movimiento().normalized()).is_equal_approx(
		Vector3.FORWARD, Vector3.ONE * 0.001
	)


func test_doble_toque_mientras_anda_pasa_a_correr_al_nuevo_punto() -> void:
	_b.frame(BancoFsm.toque(DESTINO))
	_b.frame(BancoFsm.doble_toque(OTRO))
	assert_that(_b.estado()).is_equal(EstadoJugador.CORRER)
	assert_that(_b.seguidor.destino).is_equal(OTRO)


func test_toque_simple_mientras_corre_pasa_a_andar() -> void:
	_b.frame(BancoFsm.doble_toque(DESTINO))
	_b.frame(BancoFsm.toque(OTRO))
	assert_that(_b.estado()).is_equal(EstadoJugador.ANDAR)


func test_al_llegar_pasa_a_reposo_y_quita_la_orden() -> void:
	_b.frame(BancoFsm.doble_toque(DESTINO))
	_b.seguidor.llegado = true
	_b.frame()
	assert_that(_b.estado()).is_equal(EstadoJugador.REPOSO)
	assert_bool(_b.contexto.tiene_orden).is_false()


func test_cancelar_mientras_anda_pasa_a_reposo() -> void:
	_b.frame(BancoFsm.toque(DESTINO))
	_b.frame(BancoFsm.cancelar())
	assert_that(_b.estado()).is_equal(EstadoJugador.REPOSO)
	assert_bool(_b.seguidor.activo).is_false()


func test_avisa_al_fijar_y_quitar_la_orden() -> void:
	var avisos: Array = []
	_b.contexto.orden_cambiada.connect(
		func(d: Variant, m: StringName) -> void: avisos.append([d, m])
	)
	_b.frame(BancoFsm.toque(DESTINO))
	_b.frame(BancoFsm.cancelar())
	assert_array(avisos).is_equal([[DESTINO, IntencionJugador.MODO_ANDAR], [null, &""]])


func test_atacar_cancela_la_orden() -> void:
	_b.frame(BancoFsm.doble_toque(DESTINO))
	_b.frame(BancoFsm.atacar())
	assert_that(_b.estado()).is_equal(EstadoJugador.ATACAR)
	assert_bool(_b.contexto.tiene_orden).is_false()


func test_matar_desde_cualquier_estado_vivo() -> void:
	for preparar: IntencionJugador in [
		IntencionJugador.new(),
		BancoFsm.toque(DESTINO),
		BancoFsm.doble_toque(DESTINO),
		BancoFsm.agacharse(),
		BancoFsm.atacar(),
	]:
		var banco := BancoFsm.new(self)
		banco.frame(preparar)
		assert_bool(banco.maquina.cambiar_a(EstadoJugador.MORIR)).is_true()
		assert_that(banco.estado()).is_equal(EstadoJugador.MORIR)
		banco.liberar()


func test_morir_es_terminal_e_ignora_la_entrada() -> void:
	_b.maquina.cambiar_a(EstadoJugador.MORIR)
	_b.frame(BancoFsm.doble_toque(DESTINO))
	_b.frame(BancoFsm.agacharse())
	_b.frame(BancoFsm.atacar())
	assert_that(_b.estado()).is_equal(EstadoJugador.MORIR)
	assert_bool(_b.contexto.tiene_orden).is_false()
	for estado: StringName in [EstadoJugador.REPOSO, EstadoJugador.ANDAR, EstadoJugador.MORIR]:
		assert_bool(_b.maquina.cambiar_a(estado)).is_false()


func test_rechaza_transiciones_invalidas() -> void:
	_b.frame(BancoFsm.atacar())
	assert_bool(_b.maquina.cambiar_a(EstadoJugador.ANDAR)).is_false()
	assert_bool(_b.maquina.cambiar_a(EstadoJugador.CORRER)).is_false()
	assert_bool(_b.maquina.cambiar_a(&"volar")).is_false()
	assert_that(_b.estado()).is_equal(EstadoJugador.ATACAR)


func test_emite_estado_cambiado() -> void:
	var cambios: Array = []
	_b.maquina.estado_cambiado.connect(
		func(a: StringName, n: StringName) -> void: cambios.append([a, n])
	)
	_b.frame(BancoFsm.toque(DESTINO))
	assert_array(cambios).is_equal([[EstadoJugador.REPOSO, EstadoJugador.ANDAR]])


func test_viaja_al_nodo_de_animacion_de_cada_estado() -> void:
	_b.frame(BancoFsm.agacharse())
	assert_that(_b.animacion.nodo_actual()).is_equal(ControlAnimacionJugador.NODO_AGACHADO)
	_b.frame(BancoFsm.atacar())
	assert_that(_b.animacion.nodo_actual()).is_equal(ControlAnimacionJugador.NODO_ATACAR)
	_b.maquina.cambiar_a(EstadoJugador.MORIR)
	assert_that(_b.animacion.nodo_actual()).is_equal(ControlAnimacionJugador.NODO_MORIR)


func test_frena_al_acercarse_al_destino() -> void:
	_b.frame(BancoFsm.doble_toque(DESTINO))
	_b.seguidor.restante = 0.3
	_b.frame()
	var parametros := _b.cuerpo.parametros
	var esperada := parametros.velocidad_correr * 0.3 / parametros.frenada_anticipada
	assert_float(_b.cuerpo.ultimo_movimiento().length()).is_equal_approx(esperada, 0.001)
