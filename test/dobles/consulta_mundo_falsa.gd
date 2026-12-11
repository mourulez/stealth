class_name ConsultaMundoFalsa
extends ConsultaMundo
## Doble del mundo físico para [SelectorDestino]: el test fija el impacto del rayo
## y el desplazamiento del punto más cercano del navmesh.

## [code]{}[/code] (sin impacto) o [code]{"posicion": Vector3, "es_suelo": bool}[/code].
var impacto: Dictionary = {}
## Se suma al punto consultado para simular el ajuste al navmesh.
var ajuste_navmesh: Vector3 = Vector3.ZERO
var rayos: Array[Array] = []


func lanzar_rayo(desde: Vector3, hasta: Vector3) -> Dictionary:
	rayos.append([desde, hasta])
	return impacto


func punto_navegable_cercano(punto: Vector3) -> Vector3:
	return punto + ajuste_navmesh
