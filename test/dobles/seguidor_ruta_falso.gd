class_name SeguidorRutaFalso
extends SeguidorRuta
## Doble de [SeguidorRuta]: ruta recta en [member direccion] sin navmesh. El test
## decide cuándo se llega con [member llegado].

var destino: Vector3 = Vector3.ZERO
var activo: bool = false
var llegado: bool = false
var direccion: Vector3 = Vector3.FORWARD
var restante: float = 10.0


func fijar_destino(nuevo_destino: Vector3) -> void:
	destino = nuevo_destino
	activo = true
	llegado = false


func cancelar() -> void:
	activo = false


func esta_activo() -> bool:
	return activo


func ha_llegado() -> bool:
	return activo and llegado


func direccion_siguiente(_desde: Vector3) -> Vector3:
	return direccion if activo and not llegado else Vector3.ZERO


func distancia_restante(_desde: Vector3) -> float:
	return restante
