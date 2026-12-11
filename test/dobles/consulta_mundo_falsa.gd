class_name ConsultaMundoFalsa
extends ConsultaMundo
## Doble del mundo físico para [SelectorDestino]: el test fija los impactos de los
## rayos y el desplazamiento del punto más cercano del navmesh.

## Impactos de los rayos sucesivos, en orden: cada rayo devuelve el siguiente
## ([code]{"posicion": Vector3, "es_suelo": bool}[/code]); agotados, no hay impacto.
var impactos: Array[Dictionary] = []
## Se suma al punto consultado para simular el ajuste al navmesh.
var ajuste_navmesh: Vector3 = Vector3.ZERO
var rayos: Array[Array] = []


func lanzar_rayo(desde: Vector3, hasta: Vector3) -> Dictionary:
	var indice := rayos.size()
	rayos.append([desde, hasta])
	return impactos[indice] if indice < impactos.size() else {}


func punto_navegable_cercano(punto: Vector3) -> Vector3:
	return punto + ajuste_navmesh
