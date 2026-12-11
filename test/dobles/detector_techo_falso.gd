class_name DetectorTechoFalso
extends DetectorTecho
## Doble de [DetectorTecho]: el test fija si hay techo encima o delante.

var techo_encima: bool = false
var techo_delante: bool = false


func _ready() -> void:
	pass


func hay_espacio_para_levantarse() -> bool:
	return not techo_encima


func hay_techo_bajo_delante(_direccion: Vector3) -> bool:
	return techo_encima or techo_delante
