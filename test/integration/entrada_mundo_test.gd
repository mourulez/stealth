extends GdUnitTestSuite
## Toques reales (eventos empujados al viewport) sobre la escena del prototipo:
## toque simple anda, doble toque corre, tocar al jugador para, el suelo pisable
## tapado por muros o bloques también se alcanza, los botones no mueven al
## personaje, el clic emulado de un toque se ignora y el pellizco o la rueda hacen
## zoom sin dejar orden.

const ESCENA_PROTOTIPO := preload("res://features/niveles/prototipo/prototipo.tscn")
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

var _prototipo: Node3D
var _entrada: EntradaMundo
var _camara: CamaraSeguimiento
var _jugador: Jugador
var _tiempo: float = 100.0
var _ordenes: Array[Dictionary] = []
var _cancelaciones: int = 0


func before_test() -> void:
	_prototipo = ESCENA_PROTOTIPO.instantiate()
	(_prototipo.get_node("InterfazTactil") as InterfazTactil).forzar_visible = true
	var mapa := get_tree().root.get_world_3d().navigation_map
	var iteracion_inicial := NavigationServer3D.map_get_iteration_id(mapa)
	add_child(_prototipo)
	_entrada = _prototipo.get_node("%EntradaMundo")
	_camara = _prototipo.get_node("%Camara")
	_jugador = _prototipo.get_node("%Jugador")
	_tiempo = 100.0
	_ordenes.clear()
	_cancelaciones = 0
	_entrada.reloj = func() -> float: return _tiempo
	_entrada.destino_ordenado.connect(
		func(destino: Vector3, modo: StringName) -> void:
			_ordenes.append({"destino": destino, "modo": modo})
	)
	_entrada.cancelacion_ordenada.connect(func() -> void: _cancelaciones += 1)
	var listo := await EscenarioPrueba.esperar_navegacion(
		get_tree(), mapa, _jugador.global_position, iteracion_inicial
	)
	assert(listo, "El mapa de navegación no incluyó el nivel")
	# Un frame de proceso más: la interfaz ya tiene su disposición y la cámara su sitio.
	await get_tree().process_frame


func after_test() -> void:
	EscenarioPrueba.liberar(_prototipo)


func test_los_puntos_de_prueba_son_suelo_navegable_y_no_caen_bajo_la_interfaz() -> void:
	var mapa := get_tree().root.get_world_3d().navigation_map
	for punto: Vector3 in [PUNTO_SUELO, OTRO_PUNTO_SUELO]:
		var cercano := NavigationServer3D.map_get_closest_point(mapa, punto)
		assert_float(_distancia_plana(cercano, punto)).is_less(0.05)
		var en_pantalla := _en_pantalla(punto)
		assert_bool(get_viewport().get_visible_rect().has_point(en_pantalla)).is_true()
		assert_object(_control_en(en_pantalla)).is_null()


func test_los_puntos_ocultos_son_navegables_y_los_tapa_la_geometria() -> void:
	_encuadrar(FOCO_SUELO_OCULTO)
	var mapa := get_tree().root.get_world_3d().navigation_map
	for punto: Vector3 in [PUNTO_CONDUCTO, PUNTO_TRAS_MURO]:
		var cercano := NavigationServer3D.map_get_closest_point(mapa, punto)
		assert_float(_distancia_plana(cercano, punto)).is_less(0.05)
		_comprobar_tocable(punto)
		# El primer impacto del rayo hacia el punto no es suelo: está tapado.
		var hacia := (punto - _camara.global_position).normalized()
		var consulta := PhysicsRayQueryParameters3D.create(
			_camara.global_position, punto + hacia * 0.05, _entrada.mascara_rayo
		)
		var impacto := get_tree().root.get_world_3d().direct_space_state.intersect_ray(consulta)
		assert_bool(impacto.is_empty()).is_false()
		var tapa: CollisionObject3D = impacto["collider"]
		assert_int(tapa.collision_layer & _entrada.capa_suelo).is_equal(0)


func test_tocar_el_bloque_sobre_el_conducto_lleva_al_conducto() -> void:
	_encuadrar(FOCO_SUELO_OCULTO)
	_tocar(_en_pantalla(PUNTO_CONDUCTO))
	assert_int(_ordenes.size()).is_equal(1)
	assert_float(_distancia_plana(_ordenes[0]["destino"] as Vector3, PUNTO_CONDUCTO)).is_less(0.1)


func test_clic_en_el_muro_lleva_al_suelo_que_tapa() -> void:
	_encuadrar(FOCO_SUELO_OCULTO)
	_clic(_en_pantalla(PUNTO_TRAS_MURO), 0)
	assert_int(_ordenes.size()).is_equal(1)
	assert_float(_distancia_plana(_ordenes[0]["destino"] as Vector3, PUNTO_TRAS_MURO)).is_less(0.1)


func test_tocar_un_muro_sin_suelo_detras_no_da_orden() -> void:
	_encuadrar(FOCO_SUELO_OCULTO)
	_comprobar_tocable(PUNTO_MURO_EXTERIOR)
	_tocar(_en_pantalla(PUNTO_MURO_EXTERIOR))
	assert_int(_ordenes.size()).is_equal(0)
	assert_int(_cancelaciones).is_equal(0)


func test_toque_simple_ordena_andar_y_el_jugador_anda() -> void:
	_tocar(_en_pantalla(PUNTO_SUELO))
	assert_int(_ordenes.size()).is_equal(1)
	assert_that(_ordenes[0]["modo"]).is_equal(IntencionJugador.MODO_ANDAR)
	assert_float(_distancia_plana(_ordenes[0]["destino"] as Vector3, PUNTO_SUELO)).is_less(0.1)
	var anda := await _esperar(
		func() -> bool: return _jugador.estado_actual() == EstadoJugador.ANDAR, 10
	)
	assert_bool(anda).is_true()


func test_doble_toque_ordena_correr() -> void:
	var posicion := _en_pantalla(PUNTO_SUELO)
	_tocar(posicion)
	_tiempo += 0.1
	_tocar(posicion + Vector2(5, 0))
	assert_int(_ordenes.size()).is_equal(2)
	assert_that(_ordenes[1]["modo"]).is_equal(IntencionJugador.MODO_CORRER)
	var corre := await _esperar(
		func() -> bool: return _jugador.estado_actual() == EstadoJugador.CORRER, 10
	)
	assert_bool(corre).is_true()


func test_dos_toques_separados_en_el_tiempo_son_dos_toques_simples() -> void:
	var posicion := _en_pantalla(PUNTO_SUELO)
	_tocar(posicion)
	_tiempo += 1.0
	_tocar(posicion)
	assert_int(_ordenes.size()).is_equal(2)
	assert_that(_ordenes[1]["modo"]).is_equal(IntencionJugador.MODO_ANDAR)


func test_el_clic_emulado_de_un_toque_no_cuenta_como_segundo_toque() -> void:
	var posicion := _en_pantalla(PUNTO_SUELO)
	_tocar(posicion)
	_clic(posicion, InputEvent.DEVICE_ID_EMULATION)
	assert_int(_ordenes.size()).is_equal(1)
	assert_that(_ordenes[0]["modo"]).is_equal(IntencionJugador.MODO_ANDAR)


func test_el_clic_de_raton_ordena_igual_que_un_toque() -> void:
	_clic(_en_pantalla(PUNTO_SUELO), 0)
	assert_int(_ordenes.size()).is_equal(1)
	assert_that(_ordenes[0]["modo"]).is_equal(IntencionJugador.MODO_ANDAR)


func test_tocar_al_jugador_cancela_la_orden_y_se_para() -> void:
	_tocar(_en_pantalla(PUNTO_SUELO))
	await _esperar(func() -> bool: return _jugador.estado_actual() == EstadoJugador.ANDAR, 10)
	_tocar(_camara.unproject_position(_jugador.global_position + Vector3.UP * 0.9))
	assert_int(_cancelaciones).is_equal(1)
	var para := await _esperar(
		func() -> bool: return _jugador.estado_actual() == EstadoJugador.REPOSO, 10
	)
	assert_bool(para).is_true()


func test_tocar_un_boton_no_mueve_al_personaje_y_pulsa_su_accion() -> void:
	var boton := _prototipo.get_node("InterfazTactil/%BotonAtacar") as BotonAccion
	var centro := boton.get_global_rect().get_center()
	_toque(0, centro, true)
	_clic(centro, InputEvent.DEVICE_ID_EMULATION)
	assert_bool(Input.is_action_pressed(&"atacar")).is_true()
	_toque(0, centro, false)
	_clic(centro, InputEvent.DEVICE_ID_EMULATION, false)
	assert_bool(Input.is_action_pressed(&"atacar")).is_false()
	assert_int(_ordenes.size()).is_equal(0)
	assert_int(_cancelaciones).is_equal(0)


func test_pellizco_hace_zoom_y_deshace_la_orden_del_primer_dedo() -> void:
	# Orden previa que debe sobrevivir al pellizco.
	_tocar(_en_pantalla(OTRO_PUNTO_SUELO))
	_tiempo += 1.0
	var distancia_inicial := _camara.distancia_objetivo()
	var centro := _en_pantalla(PUNTO_SUELO)
	_toque(0, centro - Vector2(50, 0), true)
	_toque(1, centro + Vector2(50, 0), true)
	# El primer dedo ordenó; el segundo la deshace y vuelve a la orden previa.
	assert_int(_ordenes.size()).is_equal(3)
	assert_float(_distancia_plana(_ordenes[2]["destino"] as Vector3, OTRO_PUNTO_SUELO)).is_less(0.1)
	# Separar los dedos acerca la cámara.
	_arrastre(1, centro + Vector2(150, 0))
	assert_float(_camara.distancia_objetivo()).is_less(distancia_inicial)
	_toque(1, centro + Vector2(150, 0), false)
	_toque(0, centro - Vector2(50, 0), false)
	assert_int(_ordenes.size()).is_equal(3)


func test_pellizco_sin_orden_previa_cancela() -> void:
	var centro := _en_pantalla(PUNTO_SUELO)
	_toque(0, centro - Vector2(50, 0), true)
	_toque(1, centro + Vector2(50, 0), true)
	assert_int(_ordenes.size()).is_equal(1)
	assert_int(_cancelaciones).is_equal(1)


func test_rueda_y_gesto_de_aumento_hacen_zoom() -> void:
	var distancia := _camara.distancia_objetivo()
	_rueda(MOUSE_BUTTON_WHEEL_UP)
	assert_float(_camara.distancia_objetivo()).is_less(distancia)
	distancia = _camara.distancia_objetivo()
	var gesto := InputEventMagnifyGesture.new()
	gesto.factor = 0.5
	gesto.position = _en_pantalla(PUNTO_SUELO)
	_empujar(gesto)
	assert_float(_camara.distancia_objetivo()).is_greater(distancia)
	assert_int(_ordenes.size()).is_equal(0)


## Fija la cámara mirando a [param foco] (sin seguir al jugador) a su distancia actual.
func _encuadrar(foco: Vector3) -> void:
	_camara.objetivo = null
	var distancia := _camara.distancia_objetivo()
	var ajustes := _camara.ajustes
	var t := CamaraSeguimiento.transicion(distancia, ajustes)
	var punto_mira := CamaraSeguimiento.calcular_foco(foco, null, t, ajustes)
	var giro := CamaraSeguimiento.giro_deseado(0.0, t, ajustes)
	_camara.global_transform = CamaraSeguimiento.calcular_pose(punto_mira, distancia, giro, ajustes)


func _en_pantalla(punto: Vector3) -> Vector2:
	return _camara.unproject_position(punto)


## [param punto] sale en pantalla y no cae bajo un botón de la interfaz.
func _comprobar_tocable(punto: Vector3) -> void:
	var en_pantalla := _en_pantalla(punto)
	assert_bool(get_viewport().get_visible_rect().has_point(en_pantalla)).is_true()
	assert_object(_control_en(en_pantalla)).is_null()


## Control visible de la interfaz táctil que recibiría un toque en [param posicion].
func _control_en(posicion: Vector2) -> Control:
	for control: Control in _prototipo.get_node("InterfazTactil").find_children("*", "Button"):
		if control.is_visible_in_tree() and control.get_global_rect().has_point(posicion):
			return control
	return null


func _tocar(posicion: Vector2) -> void:
	_toque(0, posicion, true)
	_toque(0, posicion, false)


func _toque(indice: int, posicion: Vector2, pulsado: bool) -> void:
	var evento := InputEventScreenTouch.new()
	evento.index = indice
	evento.position = posicion
	evento.pressed = pulsado
	_empujar(evento)


func _arrastre(indice: int, posicion: Vector2) -> void:
	var evento := InputEventScreenDrag.new()
	evento.index = indice
	evento.position = posicion
	_empujar(evento)


func _clic(posicion: Vector2, dispositivo: int, pulsado: bool = true) -> void:
	var evento := InputEventMouseButton.new()
	evento.device = dispositivo
	evento.button_index = MOUSE_BUTTON_LEFT
	evento.position = posicion
	evento.global_position = posicion
	evento.pressed = pulsado
	_empujar(evento)


func _rueda(boton: MouseButton) -> void:
	var evento := InputEventMouseButton.new()
	evento.button_index = boton
	evento.pressed = true
	evento.position = _en_pantalla(PUNTO_SUELO)
	_empujar(evento)


func _empujar(evento: InputEvent) -> void:
	get_tree().root.push_input(evento, true)


func _esperar(condicion: Callable, maximo: int) -> bool:
	for i: int in maximo:
		if condicion.call():
			return true
		await get_tree().physics_frame
	return condicion.call()


static func _distancia_plana(a: Vector3, b: Vector3) -> float:
	return Vector2(b.x - a.x, b.z - a.z).length()
