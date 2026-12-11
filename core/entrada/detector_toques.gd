class_name DetectorToques
extends RefCounted
## Decide si un toque es simple o el segundo de un doble toque.
##
## Lógica pura: el tiempo se pasa desde fuera, así los tests son deterministas.
## Un doble toque cierra el ciclo: el tercer toque seguido vuelve a ser simple.

enum Tipo { SIMPLE, DOBLE }

## Tiempo máximo entre los dos toques, en segundos.
var ventana: float
## Distancia máxima entre los dos toques, en píxeles lógicos.
var distancia_maxima: float

var _hay_toque_previo: bool = false
var _tiempo_previo: float = 0.0
var _posicion_previa: Vector2 = Vector2.ZERO


func _init(ventana_segundos: float = 0.3, distancia_pixeles: float = 48.0) -> void:
	ventana = ventana_segundos
	distancia_maxima = distancia_pixeles


## Registra un toque en [param posicion] (píxeles lógicos) en el instante [param tiempo]
## (segundos) y devuelve su tipo.
func registrar_toque(posicion: Vector2, tiempo: float) -> Tipo:
	var es_doble := (
		_hay_toque_previo
		and tiempo - _tiempo_previo <= ventana
		and posicion.distance_to(_posicion_previa) <= distancia_maxima
	)
	if es_doble:
		_hay_toque_previo = false
		return Tipo.DOBLE
	_hay_toque_previo = true
	_tiempo_previo = tiempo
	_posicion_previa = posicion
	return Tipo.SIMPLE


func reiniciar() -> void:
	_hay_toque_previo = false
