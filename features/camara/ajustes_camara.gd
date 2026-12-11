class_name AjustesCamara
extends Resource
## Tuning de [CamaraSeguimiento]. Valores de juego en [code]ajustes_camara.tres[/code].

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
@export var distancia_minima: float = 20.0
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
