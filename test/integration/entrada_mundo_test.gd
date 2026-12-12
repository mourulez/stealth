extends GdUnitTestSuite
## Toques reales (eventos empujados al viewport) sobre la escena del prototipo:
## toque simple anda, doble toque corre, tocar al jugador para, el suelo pisable
## tapado por muros o bloques también se alcanza, los botones no mueven al
## personaje, el clic emulado de un toque se ignora y el pellizco o la rueda hacen
## zoom sin dejar orden. El arrastre está en [code]arrastre_vista_test.gd[/code].

## Puntos de suelo libre en la sala de salida, cerca del jugador (sale en 4, 0, 6)
## y por su izquierda en pantalla, lejos de los botones táctiles.
const PUNTO_SUELO := Vector3(2.5, 0.0, 6.0)
const OTRO_PUNTO_SUELO := Vector3(3.0, 0.0, 8.0)
## Foco de la cámara para los toques sobre suelo oculto: deja en pantalla el
## conducto, la sala de salida y el muro norte.
const FOCO_SUELO_OCULTO := Vector3(8.0, 0.0, 7.0)
## Suelo pisable que la cámara no ve: el conducto bajo el bloque macizo y la franja
## de la sala de salida que tapa el muro del pasillo (z = 10, 3 m de alto).
const PUNTO_CONDUCTO := Vector3(11.0, 0.0, 4.6)
const PUNTO_TRAS_MURO := Vector3(7.0, 0.0, 9.5)
## Parte de arriba del muro exterior norte: detrás no hay suelo.
const PUNTO_MURO_EXTERIOR := Vector3(7.0, 3.0, 0.0)

var _p: PrototipoPrueba


func before_test() -> void:
	_p = await PrototipoPrueba.crear(self)


func after_test() -> void:
	_p.liberar()


func test_los_puntos_de_prueba_son_suelo_navegable_y_no_caen_bajo_la_interfaz() -> void:
	var mapa := get_tree().root.get_world_3d().navigation_map
	for punto: Vector3 in [PUNTO_SUELO, OTRO_PUNTO_SUELO]:
		var cercano := NavigationServer3D.map_get_closest_point(mapa, punto)
		assert_float(PrototipoPrueba.distancia_plana(cercano, punto)).is_less(0.05)
		var en_pantalla := _p.en_pantalla(punto)
		assert_bool(get_viewport().get_visible_rect().has_point(en_pantalla)).is_true()
		assert_object(_p.control_en(en_pantalla)).is_null()


func test_los_puntos_ocultos_son_navegables_y_los_tapa_la_geometria() -> void:
	_p.encuadrar(FOCO_SUELO_OCULTO)
	var mapa := get_tree().root.get_world_3d().navigation_map
	for punto: Vector3 in [PUNTO_CONDUCTO, PUNTO_TRAS_MURO]:
		var cercano := NavigationServer3D.map_get_closest_point(mapa, punto)
		assert_float(PrototipoPrueba.distancia_plana(cercano, punto)).is_less(0.05)
		_comprobar_tocable(punto)
		# El primer impacto del rayo hacia el punto no es suelo: está tapado.
		var hacia := (punto - _p.camara.global_position).normalized()
		var consulta := PhysicsRayQueryParameters3D.create(
			_p.camara.global_position, punto + hacia * 0.05, _p.entrada.mascara_rayo
		)
		var impacto := get_tree().root.get_world_3d().direct_space_state.intersect_ray(consulta)
		assert_bool(impacto.is_empty()).is_false()
		var tapa: CollisionObject3D = impacto["collider"]
		assert_int(tapa.collision_layer & _p.entrada.capa_suelo).is_equal(0)


func test_tocar_el_bloque_sobre_el_conducto_lleva_al_conducto() -> void:
	_p.encuadrar(FOCO_SUELO_OCULTO)
	_p.tocar(_p.en_pantalla(PUNTO_CONDUCTO))
	assert_int(_p.ordenes.size()).is_equal(1)
	assert_float(_p.distancia_de_orden(0, PUNTO_CONDUCTO)).is_less(0.1)


func test_clic_en_el_muro_lleva_al_suelo_que_tapa() -> void:
	_p.encuadrar(FOCO_SUELO_OCULTO)
	_p.clic(_p.en_pantalla(PUNTO_TRAS_MURO), 0)
	assert_int(_p.ordenes.size()).is_equal(1)
	assert_float(_p.distancia_de_orden(0, PUNTO_TRAS_MURO)).is_less(0.1)


func test_tocar_un_muro_sin_suelo_detras_no_da_orden() -> void:
	_p.encuadrar(FOCO_SUELO_OCULTO)
	_comprobar_tocable(PUNTO_MURO_EXTERIOR)
	_p.tocar(_p.en_pantalla(PUNTO_MURO_EXTERIOR))
	assert_int(_p.ordenes.size()).is_equal(0)
	assert_int(_p.cancelaciones).is_equal(0)
	assert_int(_p.recentrados).is_equal(0)


func test_toque_simple_ordena_andar_y_el_jugador_anda() -> void:
	_p.tocar(_p.en_pantalla(PUNTO_SUELO))
	assert_int(_p.ordenes.size()).is_equal(1)
	assert_that(_p.ordenes[0]["modo"]).is_equal(IntencionJugador.MODO_ANDAR)
	assert_float(_p.distancia_de_orden(0, PUNTO_SUELO)).is_less(0.1)
	var anda := await _p.esperar(
		func() -> bool: return _p.jugador.estado_actual() == EstadoJugador.ANDAR, 10
	)
	assert_bool(anda).is_true()


func test_doble_toque_ordena_correr() -> void:
	var posicion := _p.en_pantalla(PUNTO_SUELO)
	_p.tocar(posicion)
	_p.tiempo += 0.1
	_p.tocar(posicion + Vector2(5, 0))
	assert_int(_p.ordenes.size()).is_equal(2)
	assert_that(_p.ordenes[1]["modo"]).is_equal(IntencionJugador.MODO_CORRER)
	var corre := await _p.esperar(
		func() -> bool: return _p.jugador.estado_actual() == EstadoJugador.CORRER, 10
	)
	assert_bool(corre).is_true()


func test_dos_toques_separados_en_el_tiempo_son_dos_toques_simples() -> void:
	var posicion := _p.en_pantalla(PUNTO_SUELO)
	_p.tocar(posicion)
	_p.tiempo += 1.0
	_p.tocar(posicion)
	assert_int(_p.ordenes.size()).is_equal(2)
	assert_that(_p.ordenes[1]["modo"]).is_equal(IntencionJugador.MODO_ANDAR)


func test_el_clic_emulado_de_un_toque_no_cuenta_como_segundo_toque() -> void:
	var posicion := _p.en_pantalla(PUNTO_SUELO)
	_p.tocar(posicion)
	_p.clic(posicion, InputEvent.DEVICE_ID_EMULATION)
	assert_int(_p.ordenes.size()).is_equal(1)
	assert_that(_p.ordenes[0]["modo"]).is_equal(IntencionJugador.MODO_ANDAR)


func test_el_clic_de_raton_ordena_igual_que_un_toque() -> void:
	_p.clic(_p.en_pantalla(PUNTO_SUELO), 0)
	assert_int(_p.ordenes.size()).is_equal(1)
	assert_that(_p.ordenes[0]["modo"]).is_equal(IntencionJugador.MODO_ANDAR)


func test_tocar_al_jugador_cancela_la_orden_y_se_para() -> void:
	_p.tocar(_p.en_pantalla(PUNTO_SUELO))
	await _p.esperar(func() -> bool: return _p.jugador.estado_actual() == EstadoJugador.ANDAR, 10)
	_p.tocar(_p.camara.unproject_position(_p.jugador.global_position + Vector3.UP * 0.9))
	assert_int(_p.cancelaciones).is_equal(1)
	var para := await _p.esperar(
		func() -> bool: return _p.jugador.estado_actual() == EstadoJugador.REPOSO, 10
	)
	assert_bool(para).is_true()


func test_tocar_un_boton_no_mueve_al_personaje_y_pulsa_su_accion() -> void:
	var boton := _p.raiz.get_node("InterfazTactil/%BotonAtacar") as BotonAccion
	var centro := boton.get_global_rect().get_center()
	_p.toque(0, centro, true)
	_p.clic(centro, InputEvent.DEVICE_ID_EMULATION)
	assert_bool(Input.is_action_pressed(&"atacar")).is_true()
	_p.toque(0, centro, false)
	_p.clic(centro, InputEvent.DEVICE_ID_EMULATION, false)
	assert_bool(Input.is_action_pressed(&"atacar")).is_false()
	assert_int(_p.ordenes.size()).is_equal(0)
	assert_int(_p.cancelaciones).is_equal(0)


func test_pellizco_hace_zoom_y_deshace_la_orden_del_primer_dedo() -> void:
	# Orden previa que debe sobrevivir al pellizco.
	_p.tocar(_p.en_pantalla(OTRO_PUNTO_SUELO))
	_p.tiempo += 1.0
	var distancia_inicial := _p.camara.distancia_objetivo()
	var centro := _p.en_pantalla(PUNTO_SUELO)
	_p.toque(0, centro - Vector2(50, 0), true)
	_p.toque(1, centro + Vector2(50, 0), true)
	# El primer dedo ordenó; el segundo la deshace y vuelve a la orden previa.
	assert_int(_p.ordenes.size()).is_equal(3)
	assert_float(_p.distancia_de_orden(2, OTRO_PUNTO_SUELO)).is_less(0.1)
	# Separar los dedos acerca la cámara.
	_p.arrastre(1, centro + Vector2(150, 0))
	assert_float(_p.camara.distancia_objetivo()).is_less(distancia_inicial)
	_p.toque(1, centro + Vector2(150, 0), false)
	# El dedo que queda tampoco arrastra la vista.
	_p.arrastre(0, centro - Vector2(150, 0))
	_p.toque(0, centro - Vector2(150, 0), false)
	assert_int(_p.ordenes.size()).is_equal(3)
	assert_int(_p.arrastres.size()).is_equal(0)
	# Solo pidió recentrar el toque de la orden previa.
	assert_int(_p.recentrados).is_equal(1)


func test_pellizco_sin_orden_previa_cancela() -> void:
	var centro := _p.en_pantalla(PUNTO_SUELO)
	_p.toque(0, centro - Vector2(50, 0), true)
	_p.toque(1, centro + Vector2(50, 0), true)
	assert_int(_p.ordenes.size()).is_equal(1)
	assert_int(_p.cancelaciones).is_equal(1)


func test_rueda_y_gesto_de_aumento_hacen_zoom() -> void:
	var distancia := _p.camara.distancia_objetivo()
	_p.rueda(MOUSE_BUTTON_WHEEL_UP, _p.en_pantalla(PUNTO_SUELO))
	assert_float(_p.camara.distancia_objetivo()).is_less(distancia)
	distancia = _p.camara.distancia_objetivo()
	var gesto := InputEventMagnifyGesture.new()
	gesto.factor = 0.5
	gesto.position = _p.en_pantalla(PUNTO_SUELO)
	_p.empujar(gesto)
	assert_float(_p.camara.distancia_objetivo()).is_greater(distancia)
	assert_int(_p.ordenes.size()).is_equal(0)


## [param punto] sale en pantalla y no cae bajo un botón de la interfaz.
func _comprobar_tocable(punto: Vector3) -> void:
	var en_pantalla := _p.en_pantalla(punto)
	assert_bool(get_viewport().get_visible_rect().has_point(en_pantalla)).is_true()
	assert_object(_p.control_en(en_pantalla)).is_null()
