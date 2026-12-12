class_name DesvioCamara
extends RefCounted
## Cuánto se aparta la vista del seguimiento por los arrastres del jugador:
## desplazamiento del foco, yaw e inclinación. Lógica pura.
##
## Un arrastre gira la cámara alrededor de un pivote cuya distancia depende de la
## transición [code]t[/code] de [CamaraSeguimiento]: en el infinito con
## [code]t = 0[/code] (traslación pura) y en el foco con [code]t = 1[/code]
## (órbita alrededor del objetivo). En medio, el movimiento es un arco cuya
## curvatura crece con [code]t[/code]. El arrastre horizontal gira alrededor de un
## eje vertical con el pivote delante del foco; el vertical, alrededor de la
## derecha de la vista con el pivote bajo el foco.

## Mínimo del seno de la inclinación al pasar un arrastre vertical a metros de
## suelo: con la vista casi horizontal el suelo bajo el dedo no está definido.
const SENO_MINIMO: float = 0.17
## Metros mínimos de los radios de giro, para no dividir por cero.
const RADIO_MINIMO: float = 0.01
## Por debajo de esto (metros y radianes) la vuelta da el desvío por terminado.
const UMBRAL_NULO: float = 0.001

## Metros que se desplaza el foco, en horizontal.
var foco: Vector3 = Vector3.ZERO
## Radianes de yaw sobre el del seguimiento, en [-PI, PI].
var giro: float = 0.0
## Radianes de inclinación sobre la de la vista (positivo: más desde arriba).
var inclinacion: float = 0.0

var _volviendo: bool = false


## Aplica un arrastre de [param metros] en el plano del foco (x: el mundo hacia la
## derecha de la pantalla; y: hacia abajo) con la transición [param t]. La vista
## actual tiene yaw [param giro_vista] y, sin desvío, inclinación
## [param inclinacion_base] (radianes); la cámara está a [param distancia] del foco.
## Detiene la vuelta a cero.
func arrastrar(
	metros: Vector2,
	t: float,
	giro_vista: float,
	inclinacion_base: float,
	distancia: float,
	ajustes: AjustesCamara,
) -> void:
	_volviendo = false
	var s := metros * lerpf(1.0, ajustes.multiplicador_arrastre_cercano, t)
	var inclinacion_vista := inclinacion_base + inclinacion
	var derecha := Vector3.RIGHT.rotated(Vector3.UP, giro_vista)
	var adelante := Vector3.FORWARD.rotated(Vector3.UP, giro_vista)
	# Traslación: lo que queda del giro alrededor de un pivote lejano.
	var en_suelo := -derecha * s.x + adelante * s.y / maxf(sin(inclinacion_vista), SENO_MINIMO)
	foco = (foco + en_suelo * (1.0 - t)).limit_length(ajustes.desvio_maximo)
	# Giro: arco de longitud s con curvatura t / radio.
	var radio_horizontal := maxf(distancia * cos(inclinacion_vista), RADIO_MINIMO)
	giro = wrapf(giro - s.x * t / radio_horizontal, -PI, PI)
	inclinacion = clampf(
		inclinacion + s.y * t / maxf(distancia, RADIO_MINIMO),
		deg_to_rad(ajustes.inclinacion_minima) - inclinacion_base,
		deg_to_rad(ajustes.inclinacion_maxima) - inclinacion_base,
	)


## Ajusta el desvío al pasar la transición de [param t_anterior] a [param t_nuevo].
## Solo lo apaga, nunca lo hace crecer: al acercar se apaga el desplazamiento del
## foco (nada en la vista cercana) y al alejar el giro y la inclinación (nada en
## la lejana). Así no queda desvío que no se vea y aparezca al cambiar de zoom.
func atenuar(t_anterior: float, t_nuevo: float) -> void:
	if t_nuevo > t_anterior:
		foco *= (1.0 - t_nuevo) / (1.0 - t_anterior)
	elif t_nuevo < t_anterior:
		var factor := t_nuevo / t_anterior
		giro *= factor
		inclinacion *= factor


## Empieza a volver a cero (ver [method avanzar_vuelta]).
func recentrar() -> void:
	_volviendo = true


## Avanza [param delta] segundos la vuelta a cero, con constante de tiempo
## [param suavizado]. Sin vuelta en curso no hace nada.
func avanzar_vuelta(delta: float, suavizado: float) -> void:
	if not _volviendo:
		return
	var factor := exp(-delta / suavizado) if suavizado > 0.0 else 0.0
	foco *= factor
	giro *= factor
	inclinacion *= factor
	if es_nulo():
		foco = Vector3.ZERO
		giro = 0.0
		inclinacion = 0.0
		_volviendo = false


func esta_volviendo() -> bool:
	return _volviendo


func es_nulo() -> bool:
	return (
		foco.length() < UMBRAL_NULO and absf(giro) < UMBRAL_NULO and absf(inclinacion) < UMBRAL_NULO
	)
