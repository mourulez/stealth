class_name EscenarioPrueba
extends Node3D
## Escena mínima para tests de integración: suelo navegable, cajas de obstáculo,
## navmesh horneado con las métricas del nivel y el jugador real con su entrada.
##
## Las acciones se simulan con [method pulsar] (una pulsación para el próximo
## frame físico), sin depender del [Input] global.
##
## Los tiempos se cuentan en ticks físicos [i]completos[/i]: el escenario procesa
## la física el último ([constant PRIORIDAD_FIN_DE_TICK]) y emite
## [signal tick_completado], así que tras [code]await frames(1)[/code] todos los
## nodos (jugador incluido) han procesado exactamente un tick más.

## Emitido al final de cada tick físico, después de todos los demás nodos.
signal tick_completado

## Cómo se construye cada obstáculo: caja maciza ([BoxShape3D]) o malla de caras
## de una sola cara ([ConcavePolygonShape3D]), como las del nivel congelado.
enum FormaObstaculo { CAJA, MALLA }

const ESCENA_JUGADOR := preload("res://features/jugador/jugador.tscn")
const CAPA_MUNDO := 1
const CAPA_SUELO := 2
## Prioridad de física mayor que la de cualquier nodo del juego: procesa el último.
const PRIORIDAD_FIN_DE_TICK := 1_000_000

var jugador: Jugador
var entrada: EntradaJugador
var region: NavigationRegion3D

var _pulsaciones: Dictionary[StringName, bool] = {}
## False si el navmesh ya viene horneado (nivel real).
var _hornear: bool = true


func _init() -> void:
	name = "EscenarioPrueba"
	process_physics_priority = PRIORIDAD_FIN_DE_TICK


## Crea el escenario con suelo de [param tamano_suelo] m y los obstáculos de
## [param obstaculos] (AABB en metros, capa mundo), construidos según
## [param forma]. El jugador sale en [param inicio].
static func crear(
	obstaculos: Array[AABB],
	inicio: Vector3,
	tamano_suelo: float = 30.0,
	forma: FormaObstaculo = FormaObstaculo.CAJA,
) -> EscenarioPrueba:
	var escenario := EscenarioPrueba.new()
	escenario.region = NavigationRegion3D.new()
	escenario.region.name = "Navegacion"
	escenario.region.navigation_mesh = _navmesh()
	escenario.add_child(escenario.region)
	var mitad := tamano_suelo * 0.5
	_obstaculo(
		escenario.region,
		AABB(Vector3(-mitad, -0.2, -mitad), Vector3(tamano_suelo, 0.2, tamano_suelo)),
		CAPA_SUELO,
		FormaObstaculo.CAJA
	)
	for obstaculo: AABB in obstaculos:
		_obstaculo(escenario.region, obstaculo, CAPA_MUNDO, forma)
	escenario._anadir_jugador(inicio)
	return escenario


## Crea el escenario sobre un nivel real ([param nivel], con su navmesh ya
## horneado). El jugador sale en [param inicio].
static func crear_en_nivel(nivel: PackedScene, inicio: Vector3) -> EscenarioPrueba:
	var escenario := EscenarioPrueba.new()
	var instancia := nivel.instantiate()
	escenario.add_child(instancia)
	var regiones := instancia.find_children("*", "NavigationRegion3D", true, false)
	assert(regiones.size() == 1, "El nivel debe tener una sola región de navegación")
	escenario.region = regiones[0]
	escenario._hornear = false
	escenario._anadir_jugador(inicio)
	return escenario


## Hornea el navmesh si hace falta (ya en el árbol) y espera a que el mapa de
## navegación lo incluya (ver [method esperar_navegacion]).
func preparar() -> void:
	var mapa := get_world_3d().navigation_map
	var iteracion_inicial := NavigationServer3D.map_get_iteration_id(mapa)
	if _hornear:
		region.bake_navigation_mesh(false)
	else:
		# La región ya tiene navmesh: basta con que el mapa haya sincronizado una vez.
		iteracion_inicial = 0
	var listo := await esperar_navegacion(
		get_tree(), mapa, jugador.global_position, iteracion_inicial
	)
	assert(listo, "El mapa de navegación no incluyó el navmesh horneado")
	await tick_completado


## Saca [param nodo] del árbol y lo libera en el acto: así su región de navegación
## y sus colisionadores no se solapan con los del siguiente test.
static func liberar(nodo: Node) -> void:
	if not is_instance_valid(nodo):
		return
	if nodo.is_inside_tree():
		nodo.get_parent().remove_child(nodo)
	nodo.free()


## Espera (en frames físicos) a que el mapa [param mapa] haya avanzado de
## [param iteracion_inicial] y tenga suelo navegable bajo [param punto]. El
## servidor sincroniza el mapa de forma asíncrona y una iteración puede reflejar
## solo una parte de los cambios (p. ej. que se quitó la región del test
## anterior), por eso se comprueba el resultado y no solo la iteración.
static func esperar_navegacion(
	arbol: SceneTree, mapa: RID, punto: Vector3, iteracion_inicial: int, maximo: int = 120
) -> bool:
	for i: int in maximo:
		await arbol.physics_frame
		if NavigationServer3D.map_get_iteration_id(mapa) <= iteracion_inicial:
			continue
		var cercano := NavigationServer3D.map_get_closest_point(mapa, punto)
		if Vector2(cercano.x - punto.x, cercano.z - punto.z).length() < 0.5:
			return true
	return false


## Pulsa [param accion] para el próximo frame físico.
func pulsar(accion: StringName) -> void:
	_pulsaciones[accion] = true


func ordenar(destino: Vector3, modo: StringName = IntencionJugador.MODO_ANDAR) -> void:
	entrada.ordenar_destino(destino, modo)


## Avanza [param cantidad] frames físicos (delta fijo: determinista).
func frames(cantidad: int) -> void:
	for i: int in cantidad:
		await tick_completado


## Avanza frames hasta que [param condicion] sea cierta o se agote [param maximo].
## Devuelve los frames que tardó, o -1 si no se cumplió.
func esperar(condicion: Callable, maximo: int = 600) -> int:
	for i: int in maximo:
		if condicion.call():
			return i
		await tick_completado
	return -1


func posicion_plana() -> Vector2:
	return Vector2(jugador.global_position.x, jugador.global_position.z)


func _physics_process(_delta: float) -> void:
	tick_completado.emit()


func _anadir_jugador(inicio: Vector3) -> void:
	entrada = EntradaJugador.new()
	entrada.name = "EntradaJugador"
	entrada.lector_accion = _leer_accion
	add_child(entrada)
	jugador = ESCENA_JUGADOR.instantiate()
	jugador.entrada = entrada
	jugador.position = inicio
	add_child(jugador)


func _leer_accion(accion: StringName) -> bool:
	return _pulsaciones.erase(accion)


static func _navmesh() -> NavigationMesh:
	var navmesh := NavigationMesh.new()
	navmesh.cell_size = 0.05
	navmesh.cell_height = 0.05
	navmesh.agent_height = 1.1
	navmesh.agent_radius = 0.35
	navmesh.agent_max_climb = 0.25
	navmesh.agent_max_slope = 45.0
	navmesh.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	navmesh.geometry_collision_mask = CAPA_MUNDO | CAPA_SUELO
	return navmesh


static func _obstaculo(padre: Node, caja: AABB, capa: int, forma: FormaObstaculo) -> void:
	var cuerpo := StaticBody3D.new()
	cuerpo.collision_layer = capa
	cuerpo.collision_mask = 0
	cuerpo.position = caja.get_center()
	var colision := CollisionShape3D.new()
	if forma == FormaObstaculo.MALLA:
		var malla := BoxMesh.new()
		malla.size = caja.size
		var caras := ConcavePolygonShape3D.new()
		caras.set_faces(malla.get_faces())
		colision.shape = caras
	else:
		var caja_forma := BoxShape3D.new()
		caja_forma.size = caja.size
		colision.shape = caja_forma
	cuerpo.add_child(colision)
	padre.add_child(cuerpo)
