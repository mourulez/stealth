class_name ControlAnimacionFalso
extends ControlAnimacionJugador
## Doble de [ControlAnimacionJugador]: registra los viajes, mezclas y ritmos pedidos.

var viajes: Array[StringName] = []
var mezcla_locomocion_fijada: float = 0.0
var ritmo_locomocion_fijado: float = 1.0
var mezcla_agachado_fijada: float = 0.0
var ritmo_agachado_fijado: float = 1.0


func viajar_a(nodo: StringName) -> void:
	viajes.append(nodo)


func fijar_mezcla_locomocion(valor: float) -> void:
	mezcla_locomocion_fijada = valor


func fijar_ritmo_locomocion(valor: float) -> void:
	ritmo_locomocion_fijado = valor


func fijar_mezcla_agachado(valor: float) -> void:
	mezcla_agachado_fijada = valor


func fijar_ritmo_agachado(valor: float) -> void:
	ritmo_agachado_fijado = valor


func nodo_actual() -> StringName:
	return viajes.back() if not viajes.is_empty() else &""
