class_name ConsultaMundo
extends RefCounted
## Consultas al mundo que necesita [SelectorDestino]. Esta base no encuentra nada;
## [ConsultaMundoFisica] la implementa con el motor y los tests usan dobles.


## Lanza un rayo de [param desde] a [param hasta]. Devuelve [code]{}[/code] si no
## choca, o [code]{"posicion": Vector3, "es_suelo": bool}[/code] con el primer impacto.
func lanzar_rayo(_desde: Vector3, _hasta: Vector3) -> Dictionary:
	return {}


## Punto del navmesh más cercano a [param punto].
func punto_navegable_cercano(punto: Vector3) -> Vector3:
	return punto
