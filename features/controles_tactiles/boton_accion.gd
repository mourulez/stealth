class_name BotonAccion
extends Button
## Botón táctil que mantiene pulsada una acción del [InputMap] mientras se pulsa.
## La lógica del juego solo ve la acción, igual que con teclado.

@export var accion: StringName


func _ready() -> void:
	focus_mode = Control.FOCUS_NONE
	button_down.connect(_al_pulsar)
	button_up.connect(_al_soltar)


func _exit_tree() -> void:
	if not accion.is_empty() and Input.is_action_pressed(accion):
		Input.action_release(accion)


func _al_pulsar() -> void:
	Input.action_press(accion)


func _al_soltar() -> void:
	Input.action_release(accion)
