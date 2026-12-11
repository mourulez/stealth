class_name MargenesSeguros
extends RefCounted
## Márgenes que mantienen un [MarginContainer] dentro de la safe area de la
## pantalla (muescas, esquinas redondeadas, barras del sistema).


## Aplica a [param contenedor] los márgenes de la safe area actual más
## [param minimo] píxeles lógicos por cada lado.
static func aplicar(contenedor: MarginContainer, minimo: float) -> void:
	var margenes := calcular(
		contenedor.get_viewport().get_visible_rect().size,
		Vector2(DisplayServer.window_get_size()),
		Vector2(DisplayServer.window_get_position()),
		Rect2(DisplayServer.get_display_safe_area()),
	)
	contenedor.add_theme_constant_override("margin_left", int(margenes.x + minimo))
	contenedor.add_theme_constant_override("margin_top", int(margenes.y + minimo))
	contenedor.add_theme_constant_override("margin_right", int(margenes.z + minimo))
	contenedor.add_theme_constant_override("margin_bottom", int(margenes.w + minimo))


## Márgenes en píxeles lógicos del viewport ([code]x[/code] izquierda,
## [code]y[/code] arriba, [code]z[/code] derecha, [code]w[/code] abajo) que deja
## la safe area [param segura] (coordenadas de pantalla) en una ventana de tamaño
## [param ventana] situada en [param origen_ventana], cuyo viewport visible mide
## [param tamano_viewport]. Sin safe area o sin ventana, todo cero.
static func calcular(
	tamano_viewport: Vector2, ventana: Vector2, origen_ventana: Vector2, segura: Rect2
) -> Vector4:
	if not segura.has_area() or ventana.x <= 0.0 or ventana.y <= 0.0:
		return Vector4.ZERO
	var escala := tamano_viewport / ventana
	var relativa := Rect2(segura.position - origen_ventana, segura.size)
	return Vector4(
		maxf(relativa.position.x, 0.0) * escala.x,
		maxf(relativa.position.y, 0.0) * escala.y,
		maxf(ventana.x - relativa.end.x, 0.0) * escala.x,
		maxf(ventana.y - relativa.end.y, 0.0) * escala.y,
	)
