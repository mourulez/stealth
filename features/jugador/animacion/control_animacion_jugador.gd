class_name ControlAnimacionJugador
extends RefCounted
## Adaptador entre la FSM y el [AnimationTree]. Los estados piden nodos del árbol
## y mezclas; nunca tocan el AnimationPlayer. El árbol solo refleja: no se lee
## estado de juego de él.
##
## [code]locomocion[/code] y [code]agachado[/code] son BlendTrees con un BlendSpace1D
## ([code]mezcla[/code]) que pasa por un TimeScale ([code]ritmo[/code]): el ritmo de
## los clips sigue a la velocidad para que el paso acompañe al desplazamiento.

const NODO_LOCOMOCION: StringName = &"locomocion"
const NODO_AGACHADO: StringName = &"agachado"
const NODO_ATACAR: StringName = &"atacar"
const NODO_MORIR: StringName = &"morir"

## Nombres de los nodos dentro de los BlendTrees de locomoción y agachado.
const NODO_MEZCLA: StringName = &"mezcla"
const NODO_RITMO: StringName = &"ritmo"

const PARAMETRO_PLAYBACK: StringName = &"parameters/playback"
const PARAMETRO_LOCOMOCION: StringName = &"parameters/locomocion/mezcla/blend_position"
const PARAMETRO_RITMO_LOCOMOCION: StringName = &"parameters/locomocion/ritmo/scale"
const PARAMETRO_AGACHADO: StringName = &"parameters/agachado/mezcla/blend_position"
const PARAMETRO_RITMO_AGACHADO: StringName = &"parameters/agachado/ritmo/scale"

var _arbol: AnimationTree


func _init(arbol: AnimationTree = null) -> void:
	_arbol = arbol


## Viaja al nodo [param nodo] del árbol (una de las constantes [code]NODO_*[/code]).
func viajar_a(nodo: StringName) -> void:
	var reproduccion := _reproduccion()
	if reproduccion != null:
		reproduccion.travel(nodo)


## Ajusta mezcla y ritmo de la locomoción a la [param velocidad] horizontal.
func reflejar_locomocion(velocidad: float, parametros: ParametrosJugador) -> void:
	fijar_mezcla_locomocion(mezcla_locomocion(velocidad, parametros))
	fijar_ritmo_locomocion(ritmo_locomocion(velocidad, parametros))


## Ajusta mezcla y ritmo del agachado a la [param velocidad] horizontal.
func reflejar_agachado(velocidad: float, parametros: ParametrosJugador) -> void:
	fijar_mezcla_agachado(clampf(velocidad / parametros.velocidad_agachado, 0.0, 1.0))
	fijar_ritmo_agachado(ritmo_agachado(velocidad, parametros))


## Mezcla del blendspace de locomoción (0 reposo, 0,5 andar, 1 correr).
func fijar_mezcla_locomocion(valor: float) -> void:
	if _arbol != null:
		_arbol.set(PARAMETRO_LOCOMOCION, valor)


## Multiplicador de velocidad de reproducción de la locomoción.
func fijar_ritmo_locomocion(valor: float) -> void:
	if _arbol != null:
		_arbol.set(PARAMETRO_RITMO_LOCOMOCION, valor)


## Mezcla del blendspace de agachado (0 quieto, 1 andando).
func fijar_mezcla_agachado(valor: float) -> void:
	if _arbol != null:
		_arbol.set(PARAMETRO_AGACHADO, valor)


## Multiplicador de velocidad de reproducción del agachado.
func fijar_ritmo_agachado(valor: float) -> void:
	if _arbol != null:
		_arbol.set(PARAMETRO_RITMO_AGACHADO, valor)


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


## Ritmo de la locomoción para una velocidad horizontal. Parado vale 1 (el Idle no
## se acelera); hasta [member ParametrosJugador.velocidad_andar] crece con el peso
## del clip de andar, y de ahí en adelante el paso va a
## [code]velocidad / referencia[/code], con la referencia interpolada entre la de
## andar y la de correr igual que la mezcla. Es continuo en todo el rango.
static func ritmo_locomocion(velocidad: float, parametros: ParametrosJugador) -> float:
	var andar := parametros.velocidad_andar
	if velocidad <= andar:
		return _ritmo_desde_quieto(velocidad, andar, parametros.referencia_andar)
	var t := clampf((velocidad - andar) / (parametros.velocidad_correr - andar), 0.0, 1.0)
	var referencia := lerpf(parametros.referencia_andar, parametros.referencia_correr, t)
	return minf(velocidad, parametros.velocidad_correr) / referencia


## Ritmo del agachado: 1 quieto y [code]velocidad / referencia_agachado[/code] a
## velocidad de agachado.
static func ritmo_agachado(velocidad: float, parametros: ParametrosJugador) -> float:
	return _ritmo_desde_quieto(
		velocidad, parametros.velocidad_agachado, parametros.referencia_agachado
	)


## Ritmo de una mezcla de un clip quieto con uno en marcha cuyo peso es
## [code]velocidad / maxima[/code]: de 1 a [code]maxima / referencia[/code].
static func _ritmo_desde_quieto(velocidad: float, maxima: float, referencia: float) -> float:
	var peso := clampf(velocidad / maxima, 0.0, 1.0)
	return lerpf(1.0, maxima / referencia, peso)


func _reproduccion() -> AnimationNodeStateMachinePlayback:
	if _arbol == null:
		return null
	var reproduccion: Variant = _arbol.get(PARAMETRO_PLAYBACK)
	if reproduccion is AnimationNodeStateMachinePlayback:
		return reproduccion
	return null
