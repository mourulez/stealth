class_name CamaraSeguimiento
extends Camera3D
## Cámara elevada en perspectiva con ángulo fijo: sigue al objetivo con suavizado,
## adelanta la vista hacia el destino marcado y hace zoom entre sus límites sin
## cambiar el ángulo. No busca al objetivo: se le inyecta.

@export var objetivo: Node3D
@export var ajustes: AjustesCamara

## Destino marcado ([Vector3]) hacia el que se adelanta la vista, o [code]null[/code].
var destino: Variant = null

var _distancia: float = 25.0
var _distancia_objetivo: float = 25.0


func _ready() -> void:
	fov = ajustes.fov
	rotation = Vector3(-deg_to_rad(ajustes.inclinacion), deg_to_rad(ajustes.giro), 0.0)
	_distancia = ajustes.distancia_inicial
	_distancia_objetivo = _distancia
	if objetivo != null:
		global_position = calcular_posicion_deseada(
			objetivo.global_position, null, _distancia, ajustes
		)


func _process(delta: float) -> void:
	if objetivo == null:
		return
	_distancia = lerpf(
		_distancia, _distancia_objetivo, _factor_suavizado(ajustes.suavizado_zoom, delta)
	)
	var deseada := calcular_posicion_deseada(objetivo.global_position, destino, _distancia, ajustes)
	global_position = global_position.lerp(
		deseada, _factor_suavizado(ajustes.suavizado_seguimiento, delta)
	)


## Fija (o quita, con [code]null[/code]) el destino hacia el que adelantar la vista.
func fijar_destino(nuevo_destino: Variant) -> void:
	destino = nuevo_destino


## Multiplica la distancia por [param factor] (<1 acerca, >1 aleja), dentro de los límites.
func aplicar_zoom(factor: float) -> void:
	_distancia_objetivo = limitar_distancia(_distancia_objetivo * factor, ajustes)


func distancia_objetivo() -> float:
	return _distancia_objetivo


static func limitar_distancia(distancia: float, ajustes_camara: AjustesCamara) -> float:
	return clampf(distancia, ajustes_camara.distancia_minima, ajustes_camara.distancia_maxima)


## Posición de la cámara para un objetivo en [param posicion_objetivo], con un
## [param destino_marcado] opcional ([Vector3] o [code]null[/code]) y una distancia.
static func calcular_posicion_deseada(
	posicion_objetivo: Vector3,
	destino_marcado: Variant,
	distancia: float,
	ajustes_camara: AjustesCamara,
) -> Vector3:
	var foco := posicion_objetivo + Vector3.UP * ajustes_camara.altura_foco
	if destino_marcado is Vector3:
		var hacia: Vector3 = destino_marcado - posicion_objetivo
		hacia.y = 0.0
		var adelanto := hacia * ajustes_camara.fraccion_adelanto
		if adelanto.length() > ajustes_camara.adelanto_maximo:
			adelanto = adelanto.normalized() * ajustes_camara.adelanto_maximo
		foco += adelanto
	return foco + direccion_hacia_camara(ajustes_camara) * distancia


## Vector unitario del foco a la cámara según la inclinación y el giro fijos.
static func direccion_hacia_camara(ajustes_camara: AjustesCamara) -> Vector3:
	var inclinacion := deg_to_rad(ajustes_camara.inclinacion)
	var atras := Vector3(0.0, sin(inclinacion), cos(inclinacion))
	return atras.rotated(Vector3.UP, deg_to_rad(ajustes_camara.giro))


static func _factor_suavizado(constante_tiempo: float, delta: float) -> float:
	if constante_tiempo <= 0.0:
		return 1.0
	return 1.0 - exp(-delta / constante_tiempo)
