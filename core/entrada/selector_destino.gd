class_name SelectorDestino
extends RefCounted
## Convierte un rayo desde la cámara en un destino navegable, o en ninguno.
##
## El rayo choca con lo que tapa la vista (muros, coberturas y suelo). Lo que no
## es suelo se atraviesa: el destino es el primer suelo bajo el cursor, aunque la
## geometría lo tape con la perspectiva actual (el conducto bajo un bloque, el
## suelo detrás de un muro). Solo hay destino si el navmesh tiene un punto cerca
## de ese suelo; un muro sin suelo detrás no da orden.

const LONGITUD_RAYO: float = 500.0
## Rayos que se lanzan como mucho: el primero y uno por obstáculo atravesado.
const MAXIMO_RAYOS: int = 8
## Distancia (m) tras un impacto desde la que sale el rayo siguiente, para no
## volver a dar en la misma cara. Al salir desde dentro del obstáculo no se le
## vuelve a tocar: las mallas no chocan por detrás y las formas convexas no dan
## impacto desde dentro.
const AVANCE_TRAS_IMPACTO: float = 0.01

var consulta: ConsultaMundo
## Distancia horizontal máxima entre el impacto y el punto del navmesh.
var tolerancia_navmesh: float


func _init(consulta_mundo: ConsultaMundo, tolerancia: float = 0.75) -> void:
	consulta = consulta_mundo
	tolerancia_navmesh = tolerancia


## Devuelve el destino ([Vector3]) para el rayo, o [code]null[/code] si no hay.
func seleccionar(origen: Vector3, direccion: Vector3) -> Variant:
	var suelo: Variant = _primer_suelo(origen, direccion.normalized())
	if not suelo is Vector3:
		return null
	var punto: Vector3 = suelo
	var navegable := consulta.punto_navegable_cercano(punto)
	var separacion := Vector2(navegable.x - punto.x, navegable.z - punto.z).length()
	if separacion > tolerancia_navmesh:
		return null
	return navegable


## Primer impacto de suelo a lo largo del rayo atravesando lo que no es suelo, o
## [code]null[/code].
func _primer_suelo(origen: Vector3, direccion: Vector3) -> Variant:
	var final := origen + direccion * LONGITUD_RAYO
	var desde := origen
	for i: int in MAXIMO_RAYOS:
		var impacto := consulta.lanzar_rayo(desde, final)
		if impacto.is_empty():
			return null
		var posicion: Vector3 = impacto["posicion"]
		if impacto["es_suelo"]:
			return posicion
		desde = posicion + direccion * AVANCE_TRAS_IMPACTO
	return null
