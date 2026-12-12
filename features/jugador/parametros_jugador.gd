class_name ParametrosJugador
extends Resource
## Tuning del jugador. Los valores de juego están en [code]parametros_jugador.tres[/code].

@export_group("Velocidades")
## m/s, sigiloso.
@export var velocidad_andar: float = 2.6
## m/s.
@export var velocidad_correr: float = 7.0
## m/s.
@export var velocidad_agachado: float = 1.5
## m/s², prácticamente instantáneo.
@export var aceleracion: float = 80.0
## m/s², frena seco.
@export var deceleracion: float = 100.0
## rad/s.
@export var velocidad_giro: float = 20.0

@export_group("Toques")
## Segundos máximos entre los dos toques de un doble toque.
@export var ventana_doble_toque: float = 0.30
## Píxeles lógicos máximos entre los dos toques de un doble toque.
@export var distancia_doble_toque: float = 48.0
## Píxeles lógicos que se tiene que mover el dedo (o el ratón pulsado) para que el
## gesto sea un arrastre de la vista y no un toque para apuntar.
@export var umbral_arrastre: float = 12.0

@export_group("Navegación")
## [member NavigationAgent3D.target_desired_distance], en metros.
@export var distancia_llegada: float = 0.15
## Distancia al destino (por la ruta) a la que se empieza a frenar, en metros.
@export var frenada_anticipada: float = 0.6
## Velocidad mínima al frenar, para que siempre se llegue, en m/s.
@export var velocidad_minima_llegada: float = 0.6
## Cuánto por delante (en la dirección de la ruta) se busca un techo bajo, en metros.
@export var adelanto_techo: float = 0.6

@export_group("Ataque")
## Segundos que dura el ataque; bloquea el movimiento.
@export var duracion_ataque: float = 0.45
## Segundos desde el inicio del ataque en que se comprueba a quién golpea.
@export var momento_impacto: float = 0.2
## Metros por delante del personaje que cubre la zona de ataque.
@export var alcance_ataque: float = 1.2

@export_group("Cápsula")
@export var altura_capsula: float = 1.8
@export var radio_capsula: float = 0.35
@export var altura_capsula_agachado: float = 1.1

@export_group("Animación")
## Segundos de fundido entre estados del AnimationTree.
@export var tiempo_mezcla: float = 0.1
## m/s a las que el clip de andar va a su ritmo original; el ritmo escala con la
## velocidad real. Sin patinaje sería su velocidad natural (≈0,95 m/s, medida en
## los pies); más alta, el paso se acelera menos a cambio de algo de patinaje.
@export var referencia_andar: float = 2.0
## m/s a las que el clip de correr va a su ritmo original (natural ≈3,6 m/s).
@export var referencia_correr: float = 5.5
## m/s a las que el clip de agachado va a su ritmo original (natural ≈0,53 m/s).
@export var referencia_agachado: float = 1.5
