class_name IntencionJugador
extends RefCounted
## Lo que el jugador quiere hacer en este frame físico. Datos puros: se puede
## construir a mano en los tests, sin [Input].

const MODO_ANDAR: StringName = &"andar"
const MODO_CORRER: StringName = &"correr"

## [Vector3] con el destino de una orden nueva, o [code]null[/code] si no la hay.
var nuevo_destino: Variant = null
var modo_destino: StringName = MODO_ANDAR
var cancelar_destino: bool = false
## Pulsación de alternar agachado en este frame.
var quiere_agacharse: bool = false
## Pulsación de atacar en este frame.
var quiere_atacar: bool = false


func tiene_destino_nuevo() -> bool:
	return nuevo_destino is Vector3
