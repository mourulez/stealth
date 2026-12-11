class_name ControlAnimacionFalso
extends ControlAnimacionJugador
## Doble de [ControlAnimacionJugador]: registra los viajes y mezclas pedidos.

var viajes: Array[StringName] = []
var mezcla_locomocion_fijada: float = 0.0
var mezcla_agachado_fijada: float = 0.0


func viajar_a(nodo: StringName) -> void:
	viajes.append(nodo)


func fijar_mezcla_locomocion(valor: float) -> void:
	mezcla_locomocion_fijada = valor


func fijar_mezcla_agachado(valor: float) -> void:
	mezcla_agachado_fijada = valor


func nodo_actual() -> StringName:
	return viajes.back() if not viajes.is_empty() else &""
