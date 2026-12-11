class_name DetectorTecho
extends Node3D
## Detecta techos más bajos que la cápsula de pie, encima del personaje o justo
## por delante en la dirección de la ruta.
##
## Un techo bajo es algo en la franja entre la cabeza agachada y la de pie
## ([code]SondaAlta[/code]) con hueco libre a media altura ([code]SondaBaja[/code]).
## Así un muro (que ocupa las dos franjas) no cuenta como techo y el caso se
## resuelve igual en cualquier nivel, sin marcar zonas a mano.
##
## Las sondas empiezan siempre en espacio libre y avanzan hacia el obstáculo: la
## alta es una losa fina con la planta de la cabeza que sube desde encima de la
## cabeza agachada hasta la altura de pie. Así encuentra la cara inferior del
## techo por delante también con colisiones de caras de una sola cara
## ([ConcavePolygonShape3D], p. ej. el CSG congelado), que no se ven desde
## dentro del volumen.

## Capas que pueden ser techo o muro.
@export_flags_3d_physics var mascara: int = 0b11
## Margen sobre la cabeza agachada desde el que empieza la franja alta, en metros.
@export var margen_cabeza: float = 0.05
## Medio ancho de la sonda alta: menor que el radio de la cápsula, para no
## tocar muros a los que el personaje está pegado.
@export var medio_ancho_sonda: float = 0.25
## Grosor de la losa que sube por la franja alta, en metros.
@export var grosor_sonda: float = 0.05
## Altura de la sonda baja (comprueba que hay hueco por debajo del techo).
@export var altura_sonda_baja: float = 0.6

var _adelanto: float = 0.6
var _base_franja: float = 1.15
var _sonda_alta: ShapeCast3D
var _sonda_baja: RayCast3D


func _ready() -> void:
	if _sonda_alta == null:
		configurar(ParametrosJugador.new())


## Crea las sondas a partir de las métricas del jugador. Idempotente.
func configurar(parametros: ParametrosJugador) -> void:
	_adelanto = parametros.adelanto_techo
	if _sonda_alta == null:
		_sonda_alta = ShapeCast3D.new()
		_sonda_alta.name = "SondaAlta"
		_sonda_alta.enabled = false
		add_child(_sonda_alta)
		_sonda_baja = RayCast3D.new()
		_sonda_baja.name = "SondaBaja"
		_sonda_baja.enabled = false
		add_child(_sonda_baja)
	_base_franja = parametros.altura_capsula_agachado + margen_cabeza
	var techo_franja := parametros.altura_capsula - margen_cabeza
	var losa := BoxShape3D.new()
	losa.size = Vector3(medio_ancho_sonda * 2.0, grosor_sonda, medio_ancho_sonda * 2.0)
	_sonda_alta.shape = losa
	# La losa sube desde la base de la franja hasta que su cara superior llega arriba.
	var recorrido := maxf(techo_franja - _base_franja - grosor_sonda, 0.0)
	_sonda_alta.target_position = Vector3(0.0, recorrido, 0.0)
	_sonda_alta.collision_mask = mascara
	_sonda_alta.max_results = 1
	_sonda_baja.position = Vector3(0.0, altura_sonda_baja, 0.0)
	_sonda_baja.collision_mask = mascara


## True si cabe de pie aquí (nada en la franja de la cabeza).
func hay_espacio_para_levantarse() -> bool:
	return not _franja_alta_ocupada(Vector3.ZERO)


## True si hay un techo bajo encima o en los próximos metros en [param direccion]
## (global, horizontal).
func hay_techo_bajo_delante(direccion: Vector3) -> bool:
	var plana := Vector3(direccion.x, 0.0, direccion.z)
	if plana.length_squared() < 0.000001:
		return _franja_alta_ocupada(Vector3.ZERO)
	# Primero la sonda baja: si delante hay muro a media altura, no es un techo (y
	# la losa de la sonda alta empezaría dentro del muro).
	var local := global_basis.inverse() * (plana.normalized() * (_adelanto + medio_ancho_sonda))
	_sonda_baja.target_position = local
	_sonda_baja.force_raycast_update()
	if _sonda_baja.is_colliding():
		return false
	return _franja_alta_ocupada(plana.normalized() * _adelanto)


## True si la losa, subiendo por la franja alta en [param desplazamiento_global]
## (horizontal) respecto al personaje, choca con algo.
func _franja_alta_ocupada(desplazamiento_global: Vector3) -> bool:
	var base := Vector3(0.0, _base_franja + grosor_sonda * 0.5, 0.0)
	_sonda_alta.position = base + global_basis.inverse() * desplazamiento_global
	_sonda_alta.force_shapecast_update()
	return _sonda_alta.is_colliding()
