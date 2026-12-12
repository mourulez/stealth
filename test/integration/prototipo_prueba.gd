class_name PrototipoPrueba
extends RefCounted
## La escena del prototipo para tests de entrada: la instancia con la interfaz
## táctil visible, espera a que el navmesh esté listo, registra lo que emite
## [EntradaMundo] y empuja al viewport eventos reales de toque y ratón.
##
## El reloj de la entrada es [member tiempo]: los tests lo avanzan a mano.

const ESCENA := preload("res://features/niveles/prototipo/prototipo.tscn")

var raiz: Node3D
var entrada: EntradaMundo
var camara: CamaraSeguimiento
var jugador: Jugador
## Segundos que ve el reloj de la entrada.
var tiempo: float = 100.0
## Órdenes emitidas, como [code]{"destino", "modo"}[/code].
var ordenes: Array[Dictionary] = []
var cancelaciones: int = 0
var arrastres: Array[Vector2] = []
var recentrados: int = 0

var _arbol: SceneTree


## Instancia el prototipo bajo [param padre] y espera a que se pueda jugar.
static func crear(padre: Node) -> PrototipoPrueba:
	var prueba := PrototipoPrueba.new()
	await prueba._preparar(padre)
	return prueba


func liberar() -> void:
	EscenarioPrueba.liberar(raiz)


func en_pantalla(punto: Vector3) -> Vector2:
	return camara.unproject_position(punto)


## Fija la cámara mirando a [param foco] (sin seguir al jugador) a su distancia actual.
func encuadrar(foco: Vector3) -> void:
	camara.objetivo = null
	var distancia := camara.distancia_objetivo()
	var ajustes := camara.ajustes
	var t := CamaraSeguimiento.transicion(distancia, ajustes)
	var punto_mira := CamaraSeguimiento.calcular_foco(foco, null, t, ajustes)
	var giro := CamaraSeguimiento.giro_deseado(0.0, t, ajustes)
	camara.global_transform = CamaraSeguimiento.calcular_pose(punto_mira, distancia, giro, ajustes)


## Control visible de la interfaz táctil que recibiría un toque en [param posicion].
func control_en(posicion: Vector2) -> Control:
	for control: Control in raiz.get_node("InterfazTactil").find_children("*", "Button"):
		if control.is_visible_in_tree() and control.get_global_rect().has_point(posicion):
			return control
	return null


func tocar(posicion: Vector2) -> void:
	toque(0, posicion, true)
	toque(0, posicion, false)


func toque(indice: int, posicion: Vector2, pulsado: bool) -> void:
	var evento := InputEventScreenTouch.new()
	evento.index = indice
	evento.position = posicion
	evento.pressed = pulsado
	empujar(evento)


func arrastre(indice: int, posicion: Vector2) -> void:
	var evento := InputEventScreenDrag.new()
	evento.index = indice
	evento.position = posicion
	empujar(evento)


## Movimiento del ratón con el botón izquierdo pulsado.
func movimiento_raton(posicion: Vector2, dispositivo: int) -> void:
	var evento := InputEventMouseMotion.new()
	evento.device = dispositivo
	evento.button_mask = MOUSE_BUTTON_MASK_LEFT
	evento.position = posicion
	evento.global_position = posicion
	empujar(evento)


func clic(posicion: Vector2, dispositivo: int, pulsado: bool = true) -> void:
	var evento := InputEventMouseButton.new()
	evento.device = dispositivo
	evento.button_index = MOUSE_BUTTON_LEFT
	evento.position = posicion
	evento.global_position = posicion
	evento.pressed = pulsado
	empujar(evento)


func rueda(boton: MouseButton, posicion: Vector2) -> void:
	var evento := InputEventMouseButton.new()
	evento.button_index = boton
	evento.pressed = true
	evento.position = posicion
	empujar(evento)


func empujar(evento: InputEvent) -> void:
	_arbol.root.push_input(evento, true)


## Espera hasta [param maximo] ticks físicos a que se cumpla [param condicion].
func esperar(condicion: Callable, maximo: int) -> bool:
	for i: int in maximo:
		if condicion.call():
			return true
		await _arbol.physics_frame
	return condicion.call()


## Distancia en planta del destino de la orden [param indice] a [param punto].
func distancia_de_orden(indice: int, punto: Vector3) -> float:
	return distancia_plana(ordenes[indice]["destino"] as Vector3, punto)


static func distancia_plana(a: Vector3, b: Vector3) -> float:
	return Vector2(b.x - a.x, b.z - a.z).length()


func _preparar(padre: Node) -> void:
	_arbol = padre.get_tree()
	raiz = ESCENA.instantiate()
	(raiz.get_node("InterfazTactil") as InterfazTactil).forzar_visible = true
	var mapa := _arbol.root.get_world_3d().navigation_map
	var iteracion_inicial := NavigationServer3D.map_get_iteration_id(mapa)
	padre.add_child(raiz)
	entrada = raiz.get_node("%EntradaMundo")
	camara = raiz.get_node("%Camara")
	jugador = raiz.get_node("%Jugador")
	entrada.reloj = func() -> float: return tiempo
	entrada.destino_ordenado.connect(
		func(destino: Vector3, modo: StringName) -> void:
			ordenes.append({"destino": destino, "modo": modo})
	)
	entrada.cancelacion_ordenada.connect(func() -> void: cancelaciones += 1)
	entrada.arrastre_solicitado.connect(func(pixeles: Vector2) -> void: arrastres.append(pixeles))
	entrada.recentrado_solicitado.connect(func() -> void: recentrados += 1)
	var listo := await EscenarioPrueba.esperar_navegacion(
		_arbol, mapa, jugador.global_position, iteracion_inicial
	)
	assert(listo, "El mapa de navegación no incluyó el nivel")
	# Un frame de proceso más: la interfaz ya tiene su disposición y la cámara su sitio.
	await _arbol.process_frame
