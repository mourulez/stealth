class_name ConsultaMundoFisica
extends ConsultaMundo
## [ConsultaMundo] con el espacio físico y el mapa de navegación de un [World3D].

var _mundo: World3D
var _mascara_rayo: int
var _capa_suelo: int


## [param mascara_rayo]: capas con las que choca el rayo (lo que tapa la vista).
## [param capa_suelo]: bits de capa que cuentan como suelo navegable.
func _init(mundo: World3D, mascara_rayo: int, capa_suelo: int) -> void:
	_mundo = mundo
	_mascara_rayo = mascara_rayo
	_capa_suelo = capa_suelo


func lanzar_rayo(desde: Vector3, hasta: Vector3) -> Dictionary:
	var consulta := PhysicsRayQueryParameters3D.create(desde, hasta, _mascara_rayo)
	var impacto := _mundo.direct_space_state.intersect_ray(consulta)
	if impacto.is_empty():
		return {}
	var es_suelo := false
	var colisionador: Variant = impacto["collider"]
	if colisionador is CollisionObject3D:
		var objeto: CollisionObject3D = colisionador
		es_suelo = (objeto.collision_layer & _capa_suelo) != 0
	var posicion: Vector3 = impacto["position"]
	return {"posicion": posicion, "es_suelo": es_suelo}


func punto_navegable_cercano(punto: Vector3) -> Vector3:
	return NavigationServer3D.map_get_closest_point(_mundo.navigation_map, punto)
