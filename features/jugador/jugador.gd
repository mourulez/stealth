class_name Jugador
extends CharacterBody3D
## Cuerpo físico del jugador: aplica velocidad, gravedad, giro y postura. La FSM
## ([MaquinaEstados]) decide qué hacer; este nodo solo ofrece la API física y
## avisa hacia arriba con señales.

signal estado_cambiado(anterior: StringName, nuevo: StringName)
## Orden de movimiento fijada o quitada. [param destino] es [Vector3] o [code]null[/code].
signal orden_cambiada(destino: Variant, modo: StringName)
signal murio
## Emitida en el momento del impacto de un ataque, con los cuerpos alcanzados.
signal ataco(cuerpos: Array[Node3D])

@export var parametros: ParametrosJugador
## Fuente de intenciones; la inyecta la escena que contiene al jugador.
@export var entrada: EntradaJugador

var _gravedad: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var _forma_de_pie: CapsuleShape3D
var _forma_agachado: CapsuleShape3D
var _agachado: bool = false

@onready var _colision: CollisionShape3D = %Colision
@onready var _arbol_animacion: AnimationTree = %AnimationTree
@onready var _agente: NavigationAgent3D = %AgenteNavegacion
@onready var _detector_techo: DetectorTecho = %DetectorTecho
@onready var _maquina: MaquinaEstados = %MaquinaEstados
@onready var _zona_ataque: Area3D = %ZonaAtaque


func _ready() -> void:
	_crear_formas()
	_agente.target_desired_distance = parametros.distancia_llegada
	_detector_techo.configurar(parametros)
	var contexto := (
		ContextoJugador
		. new(
			self,
			parametros,
			ControlAnimacionJugador.new(_arbol_animacion),
			SeguidorRuta.new(_agente),
			_detector_techo,
		)
	)
	contexto.orden_cambiada.connect(orden_cambiada.emit)
	_maquina.estado_cambiado.connect(_al_cambiar_estado)
	_maquina.iniciar(contexto)


func _physics_process(delta: float) -> void:
	var intencion := entrada.consumir_intencion() if entrada != null else IntencionJugador.new()
	_maquina.procesar_fisica(delta, intencion)


## Mata al jugador (lo usarán los guardias). Sin efecto si ya está muerto.
func matar() -> void:
	_maquina.cambiar_a(EstadoJugador.MORIR)


func estado_actual() -> StringName:
	return _maquina.estado_actual()


func esta_agachado() -> bool:
	return _agachado


## Acelera o frena la velocidad horizontal hacia [param velocidad_plana], aplica
## gravedad y mueve el cuerpo.
func aplicar_movimiento(velocidad_plana: Vector3, delta: float) -> void:
	var actual := Vector3(velocity.x, 0.0, velocity.z)
	var objetivo := Vector3(velocidad_plana.x, 0.0, velocidad_plana.z)
	# Frena si la velocidad objetivo es menor o va en contra de la actual (giro brusco).
	var frena := objetivo.length_squared() < actual.length_squared() or objetivo.dot(actual) < 0.0
	var tasa := parametros.deceleracion if frena else parametros.aceleracion
	actual = actual.move_toward(objetivo, tasa * delta)
	velocity.x = actual.x
	velocity.z = actual.z
	if not is_on_floor():
		velocity.y -= _gravedad * delta
	move_and_slide()


## Para en seco el desplazamiento horizontal.
func detener() -> void:
	velocity.x = 0.0
	velocity.z = 0.0


## Gira hacia [param direccion] (horizontal) a la velocidad de giro de los parámetros.
func girar_hacia(direccion: Vector3, delta: float) -> void:
	if Vector2(direccion.x, direccion.z).length_squared() < 0.000001:
		return
	# El frente del personaje es -Z.
	var objetivo := atan2(-direccion.x, -direccion.z)
	rotation.y = rotate_toward(rotation.y, objetivo, parametros.velocidad_giro * delta)


func velocidad_horizontal() -> float:
	return Vector2(velocity.x, velocity.z).length()


## Cambia la cápsula entre de pie y agachado. Quien lo pide comprueba antes que cabe.
func fijar_postura_agachada(agachado: bool) -> void:
	_agachado = agachado
	var forma := _forma_agachado if agachado else _forma_de_pie
	_colision.shape = forma
	_colision.position.y = forma.height * 0.5


## Busca cuerpos en la zona de ataque y emite [signal ataco]. Devuelve los alcanzados.
func golpear() -> Array[Node3D]:
	var alcanzados: Array[Node3D] = []
	for forma_zona: Node in _zona_ataque.get_children():
		var colision := forma_zona as CollisionShape3D
		if colision == null or colision.shape == null:
			continue
		var consulta := PhysicsShapeQueryParameters3D.new()
		consulta.shape = colision.shape
		consulta.transform = colision.global_transform
		consulta.collision_mask = _zona_ataque.collision_mask
		consulta.exclude = [get_rid()]
		for resultado: Dictionary in get_world_3d().direct_space_state.intersect_shape(consulta):
			var colisionador: Variant = resultado["collider"]
			if not colisionador is Node3D:
				continue
			var cuerpo: Node3D = colisionador
			if not alcanzados.has(cuerpo):
				alcanzados.append(cuerpo)
	ataco.emit(alcanzados)
	return alcanzados


func _crear_formas() -> void:
	_forma_de_pie = CapsuleShape3D.new()
	_forma_de_pie.radius = parametros.radio_capsula
	_forma_de_pie.height = parametros.altura_capsula
	_forma_agachado = CapsuleShape3D.new()
	_forma_agachado.radius = parametros.radio_capsula
	_forma_agachado.height = parametros.altura_capsula_agachado
	fijar_postura_agachada(false)


func _al_cambiar_estado(anterior: StringName, nuevo: StringName) -> void:
	estado_cambiado.emit(anterior, nuevo)
	if nuevo == EstadoJugador.MORIR:
		murio.emit()
