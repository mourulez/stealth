class_name EstadoJugador
extends Node
## Estado base de la FSM del jugador. Cada estado es un nodo hijo de
## [MaquinaEstados]; pide cambios con [signal solicitar_transicion] y la máquina
## valida. El [member ctx] lo inyecta la máquina al arrancar.

signal solicitar_transicion(destino: StringName)

const REPOSO: StringName = &"reposo"
const ANDAR: StringName = &"andar"
const CORRER: StringName = &"correr"
const AGACHADO: StringName = &"agachado"
const ATACAR: StringName = &"atacar"
const MORIR: StringName = &"morir"

var ctx: ContextoJugador
## Identificador del estado (nombre del nodo en snake_case). Lo fija la máquina.
var id: StringName


func entrar(_anterior: StringName) -> void:
	pass


func salir() -> void:
	pass


func procesar_fisica(_delta: float, _intencion: IntencionJugador) -> void:
	pass


## Velocidad objetivo al acercarse al final de la ruta: lineal hasta
## [param velocidad_maxima], sin bajar de [param velocidad_minima] para llegar siempre.
static func velocidad_con_frenada(
	velocidad_maxima: float, restante: float, frenada: float, velocidad_minima: float
) -> float:
	if frenada <= 0.0:
		return velocidad_maxima
	var minima := minf(velocidad_minima, velocidad_maxima)
	return clampf(velocidad_maxima * restante / frenada, minima, velocidad_maxima)


func _transicionar(destino: StringName) -> void:
	solicitar_transicion.emit(destino)


## Estado de pie que corresponde a la orden activa.
func _estado_segun_orden() -> StringName:
	if not ctx.tiene_orden:
		return REPOSO
	return CORRER if ctx.modo == IntencionJugador.MODO_CORRER else ANDAR


## Reglas comunes de reposo, andar y correr. Devuelve true si pidió una transición.
func _procesar_ordenes_de_pie(intencion: IntencionJugador) -> bool:
	if intencion.quiere_atacar:
		_transicionar(ATACAR)
		return true
	if intencion.cancelar_destino:
		ctx.limpiar_orden()
	if intencion.tiene_destino_nuevo():
		var destino: Vector3 = intencion.nuevo_destino
		ctx.fijar_orden(destino, intencion.modo_destino)
	if intencion.quiere_agacharse:
		ctx.agachado_voluntario = true
		_transicionar(AGACHADO)
		return true
	var deseado := _estado_segun_orden()
	if deseado != id:
		_transicionar(deseado)
		return true
	return false


## Avanza por la ruta de la orden activa a [param velocidad_maxima], frenando al
## final. Si llega, quita la orden. Devuelve la dirección de avance (o cero).
func _avanzar_por_ruta(delta: float, velocidad_maxima: float) -> Vector3:
	var cuerpo := ctx.cuerpo
	if not ctx.tiene_orden or ctx.seguidor.ha_llegado():
		ctx.limpiar_orden()
		cuerpo.aplicar_movimiento(Vector3.ZERO, delta)
		return Vector3.ZERO
	var posicion := cuerpo.global_position
	var direccion := ctx.seguidor.direccion_siguiente(posicion)
	if ctx.seguidor.ha_llegado():
		ctx.limpiar_orden()
		cuerpo.aplicar_movimiento(Vector3.ZERO, delta)
		return Vector3.ZERO
	var parametros := ctx.parametros
	var velocidad := velocidad_con_frenada(
		velocidad_maxima,
		ctx.seguidor.distancia_restante(posicion),
		parametros.frenada_anticipada,
		parametros.velocidad_minima_llegada,
	)
	cuerpo.girar_hacia(direccion, delta)
	cuerpo.aplicar_movimiento(direccion * velocidad, delta)
	return direccion
