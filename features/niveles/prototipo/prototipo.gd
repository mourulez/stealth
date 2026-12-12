extends Node3D
## Escena principal del prototipo: conecta entrada, jugador, cámara, marcador e
## interfaz. Solo cablea señales; la lógica está en cada componente.

## Punto de salida del jugador dentro del nivel.
@export var inicio: Node3D

@onready var _jugador: Jugador = %Jugador
@onready var _entrada_mundo: EntradaMundo = %EntradaMundo
@onready var _entrada_jugador: EntradaJugador = %EntradaJugador
@onready var _camara: CamaraSeguimiento = %Camara
@onready var _marcador: MarcadorDestino = %MarcadorDestino


func _ready() -> void:
	if inicio != null:
		_jugador.global_transform = inicio.global_transform
	_entrada_mundo.destino_ordenado.connect(_entrada_jugador.ordenar_destino)
	_entrada_mundo.cancelacion_ordenada.connect(_entrada_jugador.ordenar_cancelar)
	_entrada_mundo.zoom_solicitado.connect(_camara.aplicar_zoom)
	_entrada_mundo.arrastre_solicitado.connect(_camara.aplicar_arrastre)
	_entrada_mundo.recentrado_solicitado.connect(_camara.recentrar)
	_jugador.orden_cambiada.connect(_al_cambiar_orden)


func _unhandled_input(evento: InputEvent) -> void:
	if not OS.is_debug_build():
		return
	if evento.is_action_pressed(&"debug_morir"):
		_jugador.matar()
		get_viewport().set_input_as_handled()
	elif evento.is_action_pressed(&"debug_revivir"):
		get_viewport().set_input_as_handled()
		get_tree().reload_current_scene()


func _al_cambiar_orden(destino: Variant, modo: StringName) -> void:
	_camara.fijar_destino(destino)
	if destino is Vector3:
		var punto: Vector3 = destino
		_marcador.mostrar(punto, modo)
	else:
		_marcador.ocultar()
