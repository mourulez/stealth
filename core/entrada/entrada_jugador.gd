class_name EntradaJugador
extends Node
## Junta las órdenes sobre el mundo (toques y clics) y las acciones del [InputMap]
## en una [IntencionJugador] por frame físico.
##
## Las acciones se leen con un [Callable] inyectable ([member lector_accion]) para
## poder construir intenciones en los tests sin [Input].

const ACCION_AGACHARSE: StringName = &"agacharse"
const ACCION_ATACAR: StringName = &"atacar"
const ACCION_CANCELAR: StringName = &"cancelar_movimiento"

## [code]func(accion: StringName) -> bool[/code]: true si la acción se pulsó en este frame.
var lector_accion: Callable = Input.is_action_just_pressed

var _destino_pendiente: Variant = null
var _modo_pendiente: StringName = IntencionJugador.MODO_ANDAR
var _cancelar_pendiente: bool = false


## Orden de ir a [param destino]. Sustituye a cualquier orden pendiente.
func ordenar_destino(destino: Vector3, modo: StringName) -> void:
	_destino_pendiente = destino
	_modo_pendiente = modo
	_cancelar_pendiente = false


func ordenar_cancelar() -> void:
	_destino_pendiente = null
	_cancelar_pendiente = true


## Devuelve la intención de este frame y vacía las órdenes pendientes.
func consumir_intencion() -> IntencionJugador:
	var intencion := IntencionJugador.new()
	intencion.nuevo_destino = _destino_pendiente
	intencion.modo_destino = _modo_pendiente
	intencion.cancelar_destino = _cancelar_pendiente or lector_accion.call(ACCION_CANCELAR)
	intencion.quiere_agacharse = lector_accion.call(ACCION_AGACHARSE)
	intencion.quiere_atacar = lector_accion.call(ACCION_ATACAR)
	if intencion.cancelar_destino:
		intencion.nuevo_destino = null
	_destino_pendiente = null
	_cancelar_pendiente = false
	return intencion
