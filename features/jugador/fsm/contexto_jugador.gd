class_name ContextoJugador
extends RefCounted
## Dependencias y estado compartido de la FSM del jugador. La máquina lo inyecta
## en cada estado al arrancar; los estados no buscan nodos.

## Emitida al fijar o quitar la orden de movimiento. [param destino] es
## [Vector3] o [code]null[/code].
signal orden_cambiada(destino: Variant, modo: StringName)

var cuerpo: Jugador
var parametros: ParametrosJugador
var animacion: ControlAnimacionJugador
var seguidor: SeguidorRuta
var techo: DetectorTecho

## Orden de movimiento activa: destino y modo (andar o correr).
var tiene_orden: bool = false
var destino: Vector3 = Vector3.ZERO
var modo: StringName = IntencionJugador.MODO_ANDAR
## True si el jugador eligió agacharse; false si se agachó solo por un techo bajo.
var agachado_voluntario: bool = false


func _init(
	cuerpo_jugador: Jugador,
	parametros_jugador: ParametrosJugador,
	control_animacion: ControlAnimacionJugador,
	seguidor_ruta: SeguidorRuta,
	detector_techo: DetectorTecho,
) -> void:
	cuerpo = cuerpo_jugador
	parametros = parametros_jugador
	animacion = control_animacion
	seguidor = seguidor_ruta
	techo = detector_techo


## Fija una orden nueva, que sustituye a la anterior.
func fijar_orden(nuevo_destino: Vector3, nuevo_modo: StringName) -> void:
	tiene_orden = true
	destino = nuevo_destino
	modo = nuevo_modo
	seguidor.fijar_destino(nuevo_destino)
	orden_cambiada.emit(nuevo_destino, nuevo_modo)


func limpiar_orden() -> void:
	if not tiene_orden:
		return
	tiene_orden = false
	seguidor.cancelar()
	orden_cambiada.emit(null, &"")
