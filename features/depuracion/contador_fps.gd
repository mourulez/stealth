class_name ContadorFps
extends CanvasLayer
## Muestra los FPS arriba a la izquierda, dentro de la safe area. Se refresca con
## un [Timer] (no en [code]_process[/code]) para no sumar trabajo por frame. Solo
## aparece en builds de depuración, salvo que se fuerce.

@export var forzar_visible: bool = false
## Segundos entre lecturas.
@export var intervalo: float = 0.5
## Margen mínimo (píxeles lógicos) al borde aunque no haya recorte de pantalla.
@export var margen_minimo: float = 24.0

@onready var _margenes: MarginContainer = %Margenes
@onready var _etiqueta: Label = %Etiqueta
@onready var _refresco: Timer = %Refresco


func _ready() -> void:
	visible = forzar_visible or OS.is_debug_build()
	if not visible:
		return
	get_viewport().size_changed.connect(_ajustar_safe_area)
	_ajustar_safe_area()
	_refresco.timeout.connect(_actualizar)
	_refresco.start(intervalo)
	_actualizar()


## Texto del contador para [param fps] fotogramas por segundo.
static func texto(fps: float) -> String:
	return "%d FPS" % roundi(fps)


func _actualizar() -> void:
	_etiqueta.text = texto(Engine.get_frames_per_second())


func _ajustar_safe_area() -> void:
	MargenesSeguros.aplicar(_margenes, margen_minimo)
