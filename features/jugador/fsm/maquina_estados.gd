class_name MaquinaEstados
extends Node
## FSM del jugador. Cada hijo [EstadoJugador] es un estado, identificado por su
## nombre en snake_case. La máquina es la autoridad del estado: valida las
## transiciones pedidas y rechaza las que no están en [constant TRANSICIONES].

signal estado_cambiado(anterior: StringName, nuevo: StringName)

const TRANSICIONES: Dictionary[StringName, Array] = {
	EstadoJugador.REPOSO:
	[
		EstadoJugador.ANDAR,
		EstadoJugador.CORRER,
		EstadoJugador.AGACHADO,
		EstadoJugador.ATACAR,
		EstadoJugador.MORIR
	],
	EstadoJugador.ANDAR:
	[
		EstadoJugador.REPOSO,
		EstadoJugador.CORRER,
		EstadoJugador.AGACHADO,
		EstadoJugador.ATACAR,
		EstadoJugador.MORIR
	],
	EstadoJugador.CORRER:
	[
		EstadoJugador.REPOSO,
		EstadoJugador.ANDAR,
		EstadoJugador.AGACHADO,
		EstadoJugador.ATACAR,
		EstadoJugador.MORIR
	],
	EstadoJugador.AGACHADO:
	[
		EstadoJugador.REPOSO,
		EstadoJugador.ANDAR,
		EstadoJugador.CORRER,
		EstadoJugador.ATACAR,
		EstadoJugador.MORIR
	],
	EstadoJugador.ATACAR: [EstadoJugador.REPOSO, EstadoJugador.AGACHADO, EstadoJugador.MORIR],
	EstadoJugador.MORIR: [],
}

@export var estado_inicial: StringName = EstadoJugador.REPOSO

var _estados: Dictionary[StringName, EstadoJugador] = {}
var _actual: EstadoJugador


## Inyecta [param contexto] en los estados hijos y entra en el estado inicial.
func iniciar(contexto: ContextoJugador) -> void:
	for hijo: Node in get_children():
		var estado := hijo as EstadoJugador
		if estado == null:
			continue
		estado.id = StringName(String(estado.name).to_snake_case())
		estado.ctx = contexto
		estado.solicitar_transicion.connect(cambiar_a)
		_estados[estado.id] = estado
	_actual = _estados[estado_inicial]
	_actual.entrar(&"")


func estado_actual() -> StringName:
	return _actual.id if _actual != null else &""


## Procesa un frame físico. Si el estado cambia, el nuevo estado actúa en este
## mismo frame (con una intención vacía) para que una orden se obedezca sin retardo.
func procesar_fisica(delta: float, intencion: IntencionJugador) -> void:
	if _actual == null:
		return
	var antes := _actual
	_actual.procesar_fisica(delta, intencion)
	if _actual != antes:
		_actual.procesar_fisica(delta, IntencionJugador.new())


## Cambia a [param destino] si la transición es válida. Devuelve si cambió.
func cambiar_a(destino: StringName) -> bool:
	if _actual == null or not _estados.has(destino):
		return false
	var permitidas: Array = TRANSICIONES.get(_actual.id, [])
	if not permitidas.has(destino):
		return false
	var anterior := _actual.id
	_actual.salir()
	_actual = _estados[destino]
	_actual.entrar(anterior)
	estado_cambiado.emit(anterior, destino)
	return true
