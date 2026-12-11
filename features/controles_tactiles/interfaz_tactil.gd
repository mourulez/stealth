class_name InterfazTactil
extends CanvasLayer
## Botones táctiles a la derecha (atacar abajo, agacharse encima). Se muestran en
## dispositivos táctiles o si se fuerza; los márgenes respetan la safe area.

@export var forzar_visible: bool = false
## Margen mínimo (píxeles lógicos) al borde aunque no haya recorte de pantalla.
@export var margen_minimo: float = 24.0

@onready var _margenes: MarginContainer = %Margenes


func _ready() -> void:
	visible = forzar_visible or DisplayServer.is_touchscreen_available()
	get_viewport().size_changed.connect(_ajustar_safe_area)
	_ajustar_safe_area()


func _ajustar_safe_area() -> void:
	MargenesSeguros.aplicar(_margenes, margen_minimo)
