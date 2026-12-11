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
	var visible_viewport := get_viewport().get_visible_rect().size
	var ventana := Vector2(DisplayServer.window_get_size())
	var segura := Rect2(DisplayServer.get_display_safe_area())
	var escala := Vector2.ONE
	if ventana.x > 0.0 and ventana.y > 0.0:
		escala = visible_viewport / ventana
	var izquierda := 0.0
	var arriba := 0.0
	var derecha := 0.0
	var abajo := 0.0
	if segura.has_area() and ventana.x > 0.0:
		var origen_ventana := Vector2(DisplayServer.window_get_position())
		var relativa := Rect2(segura.position - origen_ventana, segura.size)
		izquierda = maxf(relativa.position.x, 0.0) * escala.x
		arriba = maxf(relativa.position.y, 0.0) * escala.y
		derecha = maxf(ventana.x - relativa.end.x, 0.0) * escala.x
		abajo = maxf(ventana.y - relativa.end.y, 0.0) * escala.y
	_margenes.add_theme_constant_override("margin_left", int(izquierda + margen_minimo))
	_margenes.add_theme_constant_override("margin_top", int(arriba + margen_minimo))
	_margenes.add_theme_constant_override("margin_right", int(derecha + margen_minimo))
	_margenes.add_theme_constant_override("margin_bottom", int(abajo + margen_minimo))
