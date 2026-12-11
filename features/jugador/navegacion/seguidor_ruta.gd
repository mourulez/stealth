class_name SeguidorRuta
extends RefCounted
## Envuelve el [NavigationAgent3D]: recibe el destino y, en cada frame físico, da
## la dirección hacia el siguiente punto de la ruta y si se ha llegado. Los estados
## de movimiento lo usan; no hablan con el agente directamente.

var _agente: NavigationAgent3D
var _activo: bool = false


func _init(agente: NavigationAgent3D = null) -> void:
	_agente = agente


func fijar_destino(destino: Vector3) -> void:
	_agente.target_position = destino
	_activo = true


func cancelar() -> void:
	_activo = false


func esta_activo() -> bool:
	return _activo


## True cuando hay ruta activa y el agente ha terminado (llegó, o el destino no
## es alcanzable y llegó al último punto posible).
func ha_llegado() -> bool:
	return _activo and _agente.is_navigation_finished()


## Dirección horizontal (normalizada) hacia el siguiente punto de la ruta, o cero.
## Llamar como mucho una vez por frame físico.
func direccion_siguiente(desde: Vector3) -> Vector3:
	if not _activo or _agente.is_navigation_finished():
		return Vector3.ZERO
	var hacia := _plano(_agente.get_next_path_position() - desde)
	if hacia.length_squared() < 0.000001:
		return Vector3.ZERO
	return hacia.normalized()


## Metros que quedan por la ruta (en horizontal) desde [param desde] al destino.
func distancia_restante(desde: Vector3) -> float:
	if not _activo:
		return 0.0
	var ruta := _agente.get_current_navigation_path()
	var indice := _agente.get_current_navigation_path_index()
	if ruta.is_empty() or indice >= ruta.size():
		return _distancia_plana(desde, _agente.target_position)
	var total := _distancia_plana(desde, ruta[indice])
	for i: int in range(indice, ruta.size() - 1):
		total += _distancia_plana(ruta[i], ruta[i + 1])
	return total


static func _plano(vector: Vector3) -> Vector3:
	return Vector3(vector.x, 0.0, vector.z)


static func _distancia_plana(a: Vector3, b: Vector3) -> float:
	return Vector2(b.x - a.x, b.z - a.z).length()
