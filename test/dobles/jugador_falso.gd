class_name JugadorFalso
extends Jugador
## Doble de [Jugador] para tests de la FSM: registra las llamadas a la API física
## sin moverse. Trae los hijos únicos que espera [Jugador] para poder estar en el
## árbol, pero no arranca la máquina de estados.

var movimientos: Array[Vector3] = []
var giros: Array[Vector3] = []
var detenciones: int = 0
var golpes: int = 0
var agachado: bool = false
var velocidad_simulada: float = 0.0


func _init() -> void:
	parametros = ParametrosJugador.new()
	var hijos: Array[Node] = [
		CollisionShape3D.new(),
		AnimationTree.new(),
		NavigationAgent3D.new(),
		DetectorTecho.new(),
		MaquinaEstados.new(),
		Area3D.new(),
	]
	var nombres: Array[String] = [
		"Colision",
		"AnimationTree",
		"AgenteNavegacion",
		"DetectorTecho",
		"MaquinaEstados",
		"ZonaAtaque",
	]
	for i: int in hijos.size():
		hijos[i].name = nombres[i]
		add_child(hijos[i])
		hijos[i].owner = self
		hijos[i].unique_name_in_owner = true


func _ready() -> void:
	pass


func _physics_process(_delta: float) -> void:
	pass


func aplicar_movimiento(velocidad_plana: Vector3, _delta: float) -> void:
	movimientos.append(velocidad_plana)
	velocidad_simulada = Vector2(velocidad_plana.x, velocidad_plana.z).length()


func detener() -> void:
	detenciones += 1
	velocidad_simulada = 0.0


func girar_hacia(direccion: Vector3, _delta: float) -> void:
	giros.append(direccion)


func velocidad_horizontal() -> float:
	return velocidad_simulada


func fijar_postura_agachada(valor: bool) -> void:
	agachado = valor


func esta_agachado() -> bool:
	return agachado


func golpear() -> Array[Node3D]:
	golpes += 1
	var alcanzados: Array[Node3D] = []
	ataco.emit(alcanzados)
	return alcanzados


func ultimo_movimiento() -> Vector3:
	return movimientos.back() if not movimientos.is_empty() else Vector3.ZERO
