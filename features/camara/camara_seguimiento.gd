class_name CamaraSeguimiento
extends Camera3D
## Cámara en perspectiva que sigue al objetivo con suavizado. El zoom es una sola
## distancia: lejos, vista elevada con ángulo y yaw fijos que adelanta la vista
## hacia el destino marcado; al acercar por debajo de
## [member AjustesCamara.distancia_transicion] baja poco a poco hasta quedar sobre
## el hombro derecho, detrás del objetivo, sin meterse en los muros. No busca al
## objetivo: se le inyecta.
##
## Se suavizan el foco, la distancia y el yaw; con ellos la pose se calcula exacta
## con funciones estáticas puras ([method calcular_foco], [method calcular_pose]).
##
## Arrastrar aparta la vista del seguimiento ([method aplicar_arrastre], ver
## [DesvioCamara]): lejos la traslada y cerca gira alrededor del objetivo. El
## desvío se suma sin suavizado y vuelve a cero con [method recentrar].

@export var objetivo: Node3D
@export var ajustes: AjustesCamara
## Capas con las que choca la cámara en la vista cercana.
@export_flags_3d_physics var mascara_colision: int = 0b11

## Destino marcado ([Vector3]) hacia el que se adelanta la vista, o [code]null[/code].
var destino: Variant = null

var _distancia: float = 25.0
var _distancia_objetivo: float = 25.0
var _foco: Vector3 = Vector3.ZERO
## Radianes alrededor del eje vertical.
var _giro: float = 0.0
## Fracción del trayecto foco-cámara libre de obstáculos (1: nada en medio).
var _fraccion_libre: float = 1.0
var _consulta_colision: PhysicsShapeQueryParameters3D
var _desvio: DesvioCamara = DesvioCamara.new()
## Transición con la que se atenuó el desvío por última vez.
var _t_desvio: float = 0.0


func _ready() -> void:
	_distancia = ajustes.distancia_inicial
	_distancia_objetivo = _distancia
	_giro = deg_to_rad(ajustes.giro)
	var esfera := SphereShape3D.new()
	esfera.radius = ajustes.radio_colision
	_consulta_colision = PhysicsShapeQueryParameters3D.new()
	_consulta_colision.shape = esfera
	_consulta_colision.collision_mask = mascara_colision
	if objetivo != null:
		var t := transicion(_distancia, ajustes)
		_foco = calcular_foco(objetivo.global_position, null, t, ajustes)
		_giro = giro_deseado(_giro_objetivo(), t, ajustes)
	_t_desvio = transicion(_distancia, ajustes)
	_aplicar_pose()


func _process(delta: float) -> void:
	if objetivo == null:
		return
	actualizar(delta)


func _physics_process(delta: float) -> void:
	if objetivo == null:
		return
	var libre := 1.0
	if transicion(_distancia, ajustes) > 0.0:
		var foco := _foco + _desvio.foco
		libre = _barrer(foco, _pose_con_desvio(foco).origin)
	_fraccion_libre = seguir_fraccion_libre(
		_fraccion_libre, libre, delta, ajustes.suavizado_colision
	)


## Avanza [param delta] segundos el seguimiento (foco, zoom y giro) y coloca la cámara.
func actualizar(delta: float) -> void:
	_distancia = lerpf(
		_distancia, _distancia_objetivo, _factor_suavizado(ajustes.suavizado_zoom, delta)
	)
	var t := transicion(_distancia, ajustes)
	_desvio.atenuar(_t_desvio, t)
	_t_desvio = t
	_desvio.avanzar_vuelta(delta, ajustes.suavizado_recentrado)
	var foco_deseado := calcular_foco(objetivo.global_position, destino, t, ajustes)
	_foco = _foco.lerp(foco_deseado, _factor_suavizado(ajustes.suavizado_seguimiento, delta))
	_giro = lerp_angle(
		_giro,
		giro_deseado(_giro_objetivo(), t, ajustes),
		_factor_suavizado(ajustes.suavizado_giro, delta),
	)
	_aplicar_pose()


## Fija (o quita, con [code]null[/code]) el destino hacia el que adelantar la vista.
func fijar_destino(nuevo_destino: Variant) -> void:
	destino = nuevo_destino


## Multiplica la distancia por [param factor] (<1 acerca, >1 aleja), dentro de los límites.
func aplicar_zoom(factor: float) -> void:
	_distancia_objetivo = limitar_distancia(_distancia_objetivo * factor, ajustes)


## Aparta la vista por un arrastre de [param pixeles] (píxeles lógicos: el mundo
## sigue al dedo hacia la derecha y abajo de la pantalla). Detiene la vuelta a cero.
func aplicar_arrastre(pixeles: Vector2) -> void:
	var t := transicion(_distancia, ajustes)
	var alto := get_viewport().get_visible_rect().size.y
	var metros := pixeles * metros_por_pixel(_distancia, fov, alto)
	var inclinacion_base := deg_to_rad(inclinacion_para(t, ajustes))
	_desvio.arrastrar(metros, t, _giro + _desvio.giro, inclinacion_base, _distancia, ajustes)
	_aplicar_pose()


## Devuelve suavemente la vista apartada por arrastres al seguimiento.
func recentrar() -> void:
	_desvio.recentrar()


func desvio() -> DesvioCamara:
	return _desvio


func distancia_objetivo() -> float:
	return _distancia_objetivo


## Lleva el zoom a [param distancia] (dentro de los límites) sin suavizado.
func fijar_distancia(distancia: float) -> void:
	_distancia_objetivo = limitar_distancia(distancia, ajustes)
	_distancia = _distancia_objetivo


static func limitar_distancia(distancia: float, ajustes_camara: AjustesCamara) -> float:
	return clampf(distancia, ajustes_camara.distancia_minima, ajustes_camara.distancia_maxima)


## Avance de la transición a la vista cercana para una [param distancia]: 0 desde
## [member AjustesCamara.distancia_transicion] hacia arriba, 1 en la distancia
## mínima. Lineal en escala logarítmica (el zoom es multiplicativo) y suavizado
## en los extremos.
static func transicion(distancia: float, ajustes_camara: AjustesCamara) -> float:
	var lejos := log(ajustes_camara.distancia_transicion)
	var cerca := log(ajustes_camara.distancia_minima)
	if is_equal_approx(lejos, cerca):
		return 0.0 if distancia >= ajustes_camara.distancia_transicion else 1.0
	return smoothstep(0.0, 1.0, inverse_lerp(lejos, cerca, log(maxf(distancia, 0.001))))


## Punto al que mira la cámara para un objetivo en [param posicion_objetivo], con
## un [param destino_marcado] opcional ([Vector3] o [code]null[/code]) y la
## transición [param t]. El adelanto hacia el destino se apaga en la vista cercana.
static func calcular_foco(
	posicion_objetivo: Vector3,
	destino_marcado: Variant,
	t: float,
	ajustes_camara: AjustesCamara,
) -> Vector3:
	var altura := lerpf(ajustes_camara.altura_foco, ajustes_camara.altura_foco_cercana, t)
	var foco := posicion_objetivo + Vector3.UP * altura
	if destino_marcado is Vector3:
		var hacia: Vector3 = destino_marcado - posicion_objetivo
		hacia.y = 0.0
		var adelanto := hacia * ajustes_camara.fraccion_adelanto
		if adelanto.length() > ajustes_camara.adelanto_maximo:
			adelanto = adelanto.normalized() * ajustes_camara.adelanto_maximo
		foco += adelanto * (1.0 - t)
	return foco


## Pose de la cámara que mira a [param foco] desde [param distancia] con yaw
## [param giro] (radianes). La inclinación y el hombro dependen de la transición;
## [param desvio_inclinacion] (radianes) se suma a la inclinación.
## [param fraccion_libre] acorta el trayecto foco-cámara (colisión).
static func calcular_pose(
	foco: Vector3,
	distancia: float,
	giro: float,
	ajustes_camara: AjustesCamara,
	fraccion_libre: float = 1.0,
	desvio_inclinacion: float = 0.0,
) -> Transform3D:
	var t := transicion(distancia, ajustes_camara)
	var inclinacion := deg_to_rad(inclinacion_para(t, ajustes_camara)) + desvio_inclinacion
	var base := Basis.from_euler(Vector3(-inclinacion, giro, 0.0))
	# La cámara mira hacia -Z: +Z va del foco a la cámara y +X es su derecha.
	var desplazamiento := base.z * distancia + base.x * (ajustes_camara.desplazamiento_hombro * t)
	return Transform3D(base, foco + desplazamiento * fraccion_libre)


## Inclinación hacia abajo (grados) para la transición [param t], sin desvío.
static func inclinacion_para(t: float, ajustes_camara: AjustesCamara) -> float:
	return lerpf(ajustes_camara.inclinacion, ajustes_camara.inclinacion_cercana, t)


## Metros que recorre un píxel en el plano perpendicular a la vista a
## [param distancia], con FOV vertical [param fov_grados] (la cámara conserva el
## alto, [constant Camera3D.KEEP_HEIGHT]) y [param alto_pantalla] píxeles de alto.
static func metros_por_pixel(distancia: float, fov_grados: float, alto_pantalla: float) -> float:
	if alto_pantalla <= 0.0:
		return 0.0
	return 2.0 * distancia * tan(deg_to_rad(fov_grados) * 0.5) / alto_pantalla


## Campo de visión vertical (grados) para la transición [param t].
static func fov_para(t: float, ajustes_camara: AjustesCamara) -> float:
	return lerpf(ajustes_camara.fov, ajustes_camara.fov_cercano, t)


## Yaw (radianes) al que tiende la cámara: el fijo de los ajustes lejos y, en la
## vista cercana, [param giro_objetivo] (el del objetivo, cuyo frente es -Z: así la
## cámara queda a su espalda).
static func giro_deseado(giro_objetivo: float, t: float, ajustes_camara: AjustesCamara) -> float:
	return lerp_angle(deg_to_rad(ajustes_camara.giro), giro_objetivo, t)


## Fracción libre que se aplica ahora, desde [param actual] hacia la medida
## [param libre]: si hay que acercarse lo hace al instante (no atraviesa el muro);
## si se libera, se aleja con la constante de tiempo [param suavizado].
static func seguir_fraccion_libre(
	actual: float, libre: float, delta: float, suavizado: float
) -> float:
	if libre <= actual:
		return libre
	return lerpf(actual, libre, _factor_suavizado(suavizado, delta))


## La colisión pesa según la transición: lejos no mueve la cámara (la oclusión se
## resuelve con el toque que atraviesa y la silueta); de cerca, del todo.
static func ponderar_fraccion_libre(fraccion_libre: float, t: float) -> float:
	return lerpf(1.0, fraccion_libre, t)


func _aplicar_pose() -> void:
	var t := transicion(_distancia, ajustes)
	fov = fov_para(t, ajustes)
	var foco := _foco + _desvio.foco
	global_transform = _pose_con_desvio(foco, ponderar_fraccion_libre(_fraccion_libre, t))


func _pose_con_desvio(foco: Vector3, fraccion_libre: float = 1.0) -> Transform3D:
	return calcular_pose(
		foco, _distancia, _giro + _desvio.giro, ajustes, fraccion_libre, _desvio.inclinacion
	)


func _giro_objetivo() -> float:
	return objetivo.global_rotation.y


## Fracción de [param desde] → [param hasta] que recorre la esfera de colisión sin chocar.
func _barrer(desde: Vector3, hasta: Vector3) -> float:
	_consulta_colision.transform = Transform3D(Basis.IDENTITY, desde)
	_consulta_colision.motion = hasta - desde
	var resultado := get_world_3d().direct_space_state.cast_motion(_consulta_colision)
	return resultado[0] if resultado.size() > 0 else 1.0


static func _factor_suavizado(constante_tiempo: float, delta: float) -> float:
	if constante_tiempo <= 0.0:
		return 1.0
	return 1.0 - exp(-delta / constante_tiempo)
