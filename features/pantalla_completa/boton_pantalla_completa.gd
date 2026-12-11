class_name BotonPantallaCompleta
extends CanvasLayer
## Botón arriba a la derecha, dentro de la safe area, para entrar y salir de
## pantalla completa. Solo aparece en la versión web y si el navegador lo admite
## (Safari de iPhone no), salvo que se fuerce: en las apps nativas la ventana ya
## ocupa la pantalla.
##
## El cambio se pide desde la señal [signal BaseButton.pressed], que se emite
## mientras se procesa el evento de entrada: los navegadores solo dejan entrar en
## pantalla completa en respuesta a uno.

@export var forzar_visible: bool = false
## Margen mínimo (píxeles lógicos) al borde aunque no haya recorte de pantalla.
@export var margen_minimo: float = 24.0
@export var icono_entrar: Texture2D
@export var icono_salir: Texture2D

@onready var _margenes: MarginContainer = %Margenes
@onready var _boton: Button = %Boton


func _ready() -> void:
	var es_web := OS.has_feature("web")
	visible = forzar_visible or debe_mostrarse(es_web, es_web and _navegador_admite())
	if not visible:
		return
	_boton.pressed.connect(_alternar)
	# También salta al salir con el gesto atrás o Esc del navegador.
	get_viewport().size_changed.connect(_al_cambiar_tamano)
	_al_cambiar_tamano()


## Si el botón debe aparecer: solo en web y con la API de pantalla completa.
static func debe_mostrarse(es_web: bool, admite_pantalla_completa: bool) -> bool:
	return es_web and admite_pantalla_completa


## Modo de ventana al que se pasa al pulsar estando en [param actual].
static func modo_siguiente(actual: DisplayServer.WindowMode) -> DisplayServer.WindowMode:
	if es_pantalla_completa(actual):
		return DisplayServer.WINDOW_MODE_WINDOWED
	return DisplayServer.WINDOW_MODE_FULLSCREEN


static func es_pantalla_completa(modo: DisplayServer.WindowMode) -> bool:
	return (
		modo == DisplayServer.WINDOW_MODE_FULLSCREEN
		or modo == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN
	)


static func _navegador_admite() -> bool:
	# Se pide una cadena: en 4.7.2 un booleano de JS llega como número (1), no
	# como bool como dice la doc; la cadena se convierte sin ambigüedad.
	var admite: Variant = JavaScriptBridge.eval(
		"document.fullscreenEnabled === true ? 'si' : 'no'", true
	)
	return admite is String and admite == "si"


func _alternar() -> void:
	DisplayServer.window_set_mode(modo_siguiente(DisplayServer.window_get_mode()))
	_actualizar_icono()


func _al_cambiar_tamano() -> void:
	MargenesSeguros.aplicar(_margenes, margen_minimo)
	_actualizar_icono()


func _actualizar_icono() -> void:
	var completa := es_pantalla_completa(DisplayServer.window_get_mode())
	_boton.icon = icono_salir if completa else icono_entrar
	_boton.tooltip_text = "Salir de pantalla completa" if completa else "Pantalla completa"
