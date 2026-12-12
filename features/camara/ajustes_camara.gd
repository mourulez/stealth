class_name AjustesCamara
extends Resource
## Tuning de [CamaraSeguimiento]. Valores de juego en [code]ajustes_camara.tres[/code].
##
## Lejos (distancia ≥ [member distancia_transicion]) la vista es elevada con ángulo y
## yaw fijos. Al acercar más, la cámara pasa poco a poco a la vista cercana: baja,
## abre el FOV, se coloca sobre el hombro derecho y gira hasta quedar detrás del
## objetivo.
##
## El arrastre aparta la vista (ver [DesvioCamara]): lejos la traslada, cerca la
## gira alrededor del objetivo.

## Grados de campo de visión vertical. Bajo (teleobjetivo) para que los muros
## converjan poco hacia el punto de fuga y la vista no parezca torcida.
@export_range(10.0, 90.0) var fov: float = 30.0
## Grados de inclinación hacia abajo (0 horizontal, 90 cenital).
@export_range(10.0, 89.0) var inclinacion: float = 55.0
## Grados de giro fijo alrededor del eje vertical. 0: el norte del nivel (-Z) arriba.
@export var giro: float = 0.0

@export_group("Distancia y zoom")
## Metros del foco a la cámara al empezar.
@export var distancia_inicial: float = 25.0
## Metros de la vista cercana (fin de la transición).
@export var distancia_minima: float = 2.8
## Por encima de esta distancia la vista es la lejana; por debajo empieza la
## transición a la cercana.
@export var distancia_transicion: float = 20.0
@export var distancia_maxima: float = 54.0
## Segundos (constante de tiempo) del suavizado del zoom.
@export var suavizado_zoom: float = 0.1

@export_group("Seguimiento")
## Altura del foco sobre los pies del objetivo, en metros.
@export var altura_foco: float = 1.0
## Segundos (constante de tiempo) del suavizado del seguimiento.
@export var suavizado_seguimiento: float = 0.15
## Fracción de la distancia al destino marcado que se adelanta el foco.
@export_range(0.0, 1.0) var fraccion_adelanto: float = 0.25
## Tope del adelanto, en metros.
@export var adelanto_maximo: float = 4.0

@export_group("Vista cercana")
## Grados de campo de visión vertical en la vista cercana.
@export_range(10.0, 90.0) var fov_cercano: float = 50.0
## Grados de inclinación hacia abajo en la vista cercana.
@export_range(-30.0, 89.0) var inclinacion_cercana: float = 10.0
## Altura del foco sobre los pies del objetivo en la vista cercana, en metros.
@export var altura_foco_cercana: float = 1.5
## Metros que se desplaza la cámara a la derecha de la vista (sobre el hombro).
@export var desplazamiento_hombro: float = 0.6
## Segundos (constante de tiempo) del suavizado del giro hacia la espalda.
@export var suavizado_giro: float = 0.35

@export_group("Arrastre")
## Sensibilidad del arrastre en la vista cercana respecto a la lejana, donde el
## suelo se queda bajo el dedo (1). Se interpola con la transición.
@export var multiplicador_arrastre_cercano: float = 1.5
## Tope en metros del desplazamiento del foco por arrastre.
@export var desvio_maximo: float = 30.0
## Grados de inclinación mínima a la que se llega arrastrando (negativo: desde abajo).
@export_range(-60.0, 89.0) var inclinacion_minima: float = -20.0
## Grados de inclinación máxima a la que se llega arrastrando.
@export_range(-60.0, 89.0) var inclinacion_maxima: float = 85.0
## Segundos (constante de tiempo) de la vuelta del desvío tras una orden.
@export var suavizado_recentrado: float = 0.3

@export_group("Colisión")
## Radio en metros de la esfera que se barre del foco a la cámara.
@export var radio_colision: float = 0.25
## Segundos (constante de tiempo) que tarda en alejarse al dejar de chocar.
@export var suavizado_colision: float = 0.3
