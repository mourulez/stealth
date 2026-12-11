class_name SelectorDestino
extends RefCounted
## Convierte un rayo desde la cámara en un destino navegable, o en ninguno.
##
## El rayo choca con lo que tapa la vista (muros, coberturas y suelo). Solo hay
## destino si el primer impacto es suelo navegable y el navmesh tiene un punto
## cerca: tocar un muro o una cobertura no da orden.

const LONGITUD_RAYO: float = 500.0

var consulta: ConsultaMundo
## Distancia horizontal máxima entre el impacto y el punto del navmesh.
var tolerancia_navmesh: float


func _init(consulta_mundo: ConsultaMundo, tolerancia: float = 0.75) -> void:
	consulta = consulta_mundo
	tolerancia_navmesh = tolerancia


## Devuelve el destino ([Vector3]) para el rayo, o [code]null[/code] si no hay.
func seleccionar(origen: Vector3, direccion: Vector3) -> Variant:
	var impacto := consulta.lanzar_rayo(origen, origen + direccion.normalized() * LONGITUD_RAYO)
	if impacto.is_empty() or not impacto["es_suelo"]:
		return null
	var punto: Vector3 = impacto["posicion"]
	var navegable := consulta.punto_navegable_cercano(punto)
	var separacion := Vector2(navegable.x - punto.x, navegable.z - punto.z).length()
	if separacion > tolerancia_navmesh:
		return null
	return navegable
