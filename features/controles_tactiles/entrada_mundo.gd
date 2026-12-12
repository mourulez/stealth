class_name EntradaMundo
extends Node
## Recoge toques y clics sobre el mundo y los convierte en órdenes.
##
## Va en [method Node._unhandled_input], así que la interfaz se queda antes sus
## toques y un toque en un botón nunca mueve al personaje. El clic y el toque pasan
## por el mismo código ([DetectorToques] + [SelectorDestino]). Un gesto de dos
## dedos hace zoom y no genera orden.
##
## Arrastrar un dedo (o el ratón con el botón izquierdo) en lugar de tocar mueve
## la vista ([ClasificadorArrastre]): la orden se da al pulsar, sin esperar, y se
## deshace si el gesto resulta ser un arrastre. Al soltar un toque que dio una
## orden se pide recentrar la vista.

signal destino_ordenado(destino: Vector3, modo: StringName)
signal cancelacion_ordenada
## [param factor] < 1 acerca, > 1 aleja.
signal zoom_solicitado(factor: float)
## Arrastre de [param pixeles] (lógicos) sobre el mundo, en el sentido del dedo.
signal arrastre_solicitado(pixeles: Vector2)
## Un toque dio una orden: la vista apartada por arrastres debe volver.
signal recentrado_solicitado

@export var camara: Camera3D
## Para detectar el toque sobre el propio jugador.
@export var jugador: Node3D
@export var parametros: ParametrosJugador
## Capas con las que choca el rayo del toque (lo que tapa la vista).
@export_flags_3d_physics var mascara_rayo: int = 0b11
## Capas que cuentan como suelo navegable.
@export_flags_3d_physics var capa_suelo: int = 0b10
## Radio en píxeles lógicos alrededor del jugador en pantalla que cuenta como tocarlo.
@export var radio_toque_jugador: float = 40.0
## Altura (m) del punto del jugador que se proyecta a pantalla.
@export var altura_centro_jugador: float = 0.9
## Factor de zoom por paso de rueda.
@export var factor_zoom_rueda: float = 1.1

## [code]func() -> float[/code]: segundos. Inyectable para tests deterministas.
var reloj: Callable = func() -> float: return Time.get_ticks_usec() / 1000000.0
var selector: SelectorDestino
var detector: DetectorToques
var clasificador: ClasificadorArrastre

var _toques: Dictionary[int, Vector2] = {}
var _distancia_pellizco: float = 0.0
## Orden en curso antes del último toque (para deshacerla si resulta ser un
## arrastre o el primer dedo de un pellizco): [code]{"destino", "modo"}[/code] o vacío.
var _orden_anterior: Dictionary = {}
var _orden_actual: Dictionary = {}
## El último toque dio una orden (destino o parada) que aún se puede deshacer.
var _ultimo_toque_dio_orden: bool = false


func _ready() -> void:
	if selector == null:
		selector = SelectorDestino.new(
			ConsultaMundoFisica.new(camara.get_world_3d(), mascara_rayo, capa_suelo)
		)
	if detector == null:
		detector = DetectorToques.new(
			parametros.ventana_doble_toque, parametros.distancia_doble_toque
		)
	if clasificador == null:
		clasificador = ClasificadorArrastre.new(parametros.umbral_arrastre)


func _unhandled_input(evento: InputEvent) -> void:
	var manejado := false
	if evento is InputEventScreenTouch:
		manejado = _procesar_toque(evento as InputEventScreenTouch)
	elif evento is InputEventScreenDrag:
		manejado = _procesar_arrastre(evento as InputEventScreenDrag)
	elif evento is InputEventMouseButton:
		manejado = _procesar_raton(evento as InputEventMouseButton)
	elif evento is InputEventMouseMotion:
		manejado = _procesar_movimiento_raton(evento as InputEventMouseMotion)
	elif evento is InputEventMagnifyGesture:
		var factor := (evento as InputEventMagnifyGesture).factor
		if factor > 0.0:
			zoom_solicitado.emit(1.0 / factor)
		manejado = true
	if manejado:
		get_viewport().set_input_as_handled()


## Procesa un toque o clic en [param posicion] (píxeles lógicos del viewport).
func tocar_en(posicion: Vector2) -> void:
	_ultimo_toque_dio_orden = false
	if _toca_jugador(posicion):
		detector.reiniciar()
		_ultimo_toque_dio_orden = true
		_registrar_orden({})
		cancelacion_ordenada.emit()
		return
	var destino: Variant = selector.seleccionar(
		camara.project_ray_origin(posicion), camara.project_ray_normal(posicion)
	)
	if not destino is Vector3:
		return
	var ahora: float = reloj.call()
	var tipo := detector.registrar_toque(posicion, ahora)
	var modo := (
		IntencionJugador.MODO_CORRER
		if tipo == DetectorToques.Tipo.DOBLE
		else IntencionJugador.MODO_ANDAR
	)
	_ultimo_toque_dio_orden = true
	_registrar_orden({"destino": destino, "modo": modo})
	destino_ordenado.emit(destino, modo)


func _procesar_toque(toque: InputEventScreenTouch) -> bool:
	if not toque.pressed:
		_toques.erase(toque.index)
		if _toques.is_empty():
			_terminar_gesto()
		return true
	_toques[toque.index] = toque.position
	if _toques.size() == 1:
		_empezar_gesto(toque.position)
	elif _toques.size() == 2:
		clasificador.anular()
		_empezar_pellizco()
	return true


func _procesar_arrastre(arrastre: InputEventScreenDrag) -> bool:
	if not _toques.has(arrastre.index):
		return false
	_toques[arrastre.index] = arrastre.position
	if _toques.size() < 2:
		_mover_gesto(arrastre.position)
		return true
	var distancia := _distancia_entre_dos_primeros()
	if distancia > 0.0 and _distancia_pellizco > 0.0:
		zoom_solicitado.emit(_distancia_pellizco / distancia)
	_distancia_pellizco = distancia
	return true


func _procesar_raton(boton: InputEventMouseButton) -> bool:
	# En móvil cada toque llega también como clic emulado: ya se trató como toque.
	if boton.device == InputEvent.DEVICE_ID_EMULATION:
		return false
	match boton.button_index:
		MOUSE_BUTTON_LEFT:
			if boton.pressed:
				_empezar_gesto(boton.position)
			else:
				_terminar_gesto()
		MOUSE_BUTTON_WHEEL_UP when boton.pressed:
			zoom_solicitado.emit(1.0 / factor_zoom_rueda)
		MOUSE_BUTTON_WHEEL_DOWN when boton.pressed:
			zoom_solicitado.emit(factor_zoom_rueda)
		_:
			return false
	return true


func _procesar_movimiento_raton(movimiento: InputEventMouseMotion) -> bool:
	if movimiento.device == InputEvent.DEVICE_ID_EMULATION:
		return false
	if (movimiento.button_mask & MOUSE_BUTTON_MASK_LEFT) == 0:
		return false
	_mover_gesto(movimiento.position)
	return true


func _empezar_gesto(posicion: Vector2) -> void:
	clasificador.empezar(posicion)
	tocar_en(posicion)


## El puntero del gesto pasa a [param posicion]: si el gesto es (o se vuelve) un
## arrastre, se deshace la orden del toque y se emite el desplazamiento.
func _mover_gesto(posicion: Vector2) -> void:
	var era_arrastre := clasificador.es_arrastre()
	var desplazamiento := clasificador.mover(posicion)
	if clasificador.es_arrastre() and not era_arrastre:
		detector.reiniciar()
		_deshacer_orden_del_toque()
	if desplazamiento != Vector2.ZERO:
		arrastre_solicitado.emit(desplazamiento)


func _terminar_gesto() -> void:
	if clasificador.terminar() and _ultimo_toque_dio_orden:
		recentrado_solicitado.emit()


func _empezar_pellizco() -> void:
	_distancia_pellizco = _distancia_entre_dos_primeros()
	detector.reiniciar()
	_deshacer_orden_del_toque()


## El último toque no era para apuntar (era un arrastre o el primer dedo de un
## pellizco): si dio una orden, se deshace volviendo a la que había antes (o a
## ninguna).
func _deshacer_orden_del_toque() -> void:
	if not _ultimo_toque_dio_orden:
		return
	_ultimo_toque_dio_orden = false
	var anterior := _orden_anterior
	_registrar_orden(anterior)
	if anterior.is_empty():
		cancelacion_ordenada.emit()
	else:
		var destino: Vector3 = anterior["destino"]
		var modo: StringName = anterior["modo"]
		destino_ordenado.emit(destino, modo)


func _registrar_orden(orden: Dictionary) -> void:
	_orden_anterior = _orden_actual
	_orden_actual = orden


func _distancia_entre_dos_primeros() -> float:
	var posiciones := _toques.values()
	if posiciones.size() < 2:
		return 0.0
	var primera: Vector2 = posiciones[0]
	var segunda: Vector2 = posiciones[1]
	return primera.distance_to(segunda)


func _toca_jugador(posicion: Vector2) -> bool:
	if jugador == null:
		return false
	var centro := jugador.global_position + Vector3.UP * altura_centro_jugador
	if camara.is_position_behind(centro):
		return false
	return camara.unproject_position(centro).distance_to(posicion) <= radio_toque_jugador
