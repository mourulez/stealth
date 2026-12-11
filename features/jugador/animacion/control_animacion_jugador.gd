class_name ControlAnimacionJugador
extends RefCounted
## Adaptador entre la FSM y el [AnimationTree]. Los estados piden nodos del árbol
## y mezclas; nunca tocan el AnimationPlayer. El árbol solo refleja: no se lee
## estado de juego de él.

const NODO_LOCOMOCION: StringName = &"locomocion"
const NODO_AGACHADO: StringName = &"agachado"
const NODO_ATACAR: StringName = &"atacar"
const NODO_MORIR: StringName = &"morir"

const PARAMETRO_PLAYBACK: StringName = &"parameters/playback"
const PARAMETRO_LOCOMOCION: StringName = &"parameters/locomocion/blend_position"
const PARAMETRO_AGACHADO: StringName = &"parameters/agachado/blend_position"

var _arbol: AnimationTree


func _init(arbol: AnimationTree = null) -> void:
	_arbol = arbol


## Viaja al nodo [param nodo] del árbol (una de las constantes [code]NODO_*[/code]).
func viajar_a(nodo: StringName) -> void:
	var reproduccion := _reproduccion()
	if reproduccion != null:
		reproduccion.travel(nodo)


## Mezcla del blendspace de locomoción (0 reposo, 0,5 andar, 1 correr).
func fijar_mezcla_locomocion(valor: float) -> void:
	if _arbol != null:
		_arbol.set(PARAMETRO_LOCOMOCION, valor)


## Mezcla del blendspace de agachado (0 quieto, 1 andando).
func fijar_mezcla_agachado(valor: float) -> void:
	if _arbol != null:
		_arbol.set(PARAMETRO_AGACHADO, valor)


func nodo_actual() -> StringName:
	var reproduccion := _reproduccion()
	return reproduccion.get_current_node() if reproduccion != null else &""


## Valor del blendspace de locomoción para una velocidad horizontal: lineal a
## trozos para que andar caiga en 0,5 y correr en 1.
static func mezcla_locomocion(velocidad: float, parametros: ParametrosJugador) -> float:
	var andar := parametros.velocidad_andar
	var correr := parametros.velocidad_correr
	if velocidad <= andar:
		return 0.5 * clampf(velocidad / andar, 0.0, 1.0)
	return 0.5 + 0.5 * clampf((velocidad - andar) / (correr - andar), 0.0, 1.0)


func _reproduccion() -> AnimationNodeStateMachinePlayback:
	if _arbol == null:
		return null
	var reproduccion: Variant = _arbol.get(PARAMETRO_PLAYBACK)
	if reproduccion is AnimationNodeStateMachinePlayback:
		return reproduccion
	return null
