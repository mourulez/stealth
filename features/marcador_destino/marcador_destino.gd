class_name MarcadorDestino
extends Node3D
## Anillo en el suelo que confirma el punto marcado; color distinto si corre.

@export var material_andar: Material
@export var material_correr: Material
## Separación sobre el suelo para evitar parpadeo con él.
@export var altura: float = 0.03

@onready var _anillo: MeshInstance3D = %Anillo


func _ready() -> void:
	visible = false


func mostrar(posicion: Vector3, modo: StringName) -> void:
	global_position = posicion + Vector3.UP * altura
	_anillo.material_override = (
		material_correr if modo == IntencionJugador.MODO_CORRER else material_andar
	)
	visible = true


func ocultar() -> void:
	visible = false
