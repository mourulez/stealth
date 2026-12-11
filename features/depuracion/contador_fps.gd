class_name ContadorFps
extends CanvasLayer
## Muestra los FPS arriba a la izquierda, dentro de la safe area. Se refresca con
## un [Timer] (no en [code]_process[/code]) para no sumar trabajo por frame.
## Aparece en builds de depuración y en las exportaciones cuyo preset añade la
## feature [constant FEATURE_EXPORTACION] (p. ej. la versión web publicada), o si
## se fuerza.

## Feature tag que un preset de exportación añade (Features > Custom) para
## mostrar el contador también en release.
const FEATURE_EXPORTACION := "contador_fps"

@export var forzar_visible: bool = false
## Segundos entre lecturas.
@export var intervalo: float = 0.5
## Margen mínimo (píxeles lógicos) al borde aunque no haya recorte de pantalla.
@export var margen_minimo: float = 24.0

@onready var _margenes: MarginContainer = %Margenes
@onready var _etiqueta: Label = %Etiqueta
@onready var _refresco: Timer = %Refresco


func _ready() -> void:
	visible = (
		forzar_visible or debe_mostrarse(OS.is_debug_build(), OS.has_feature(FEATURE_EXPORTACION))
	)
	if not visible:
		return
	get_viewport().size_changed.connect(_ajustar_safe_area)
	_ajustar_safe_area()
	_refresco.timeout.connect(_actualizar)
	_refresco.start(intervalo)
	_actualizar()


## Si el contador debe aparecer: en depuración o si la exportación lo pide.
static func debe_mostrarse(es_depuracion: bool, pedido_por_exportacion: bool) -> bool:
	return es_depuracion or pedido_por_exportacion


## Texto del contador para [param fps] fotogramas por segundo.
static func texto(fps: float) -> String:
	return "%d FPS" % roundi(fps)


func _actualizar() -> void:
	_etiqueta.text = texto(Engine.get_frames_per_second())


func _ajustar_safe_area() -> void:
	MargenesSeguros.aplicar(_margenes, margen_minimo)
