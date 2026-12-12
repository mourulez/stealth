class_name ClasificadorArrastre
extends RefCounted
## Decide si un puntero pulsado (dedo o ratón) es un toque para apuntar o un
## arrastre, y da el desplazamiento del arrastre.
##
## Lógica pura, en píxeles lógicos. El toque no espera: quien lo usa ordena al
## pulsar y deshace la orden si el gesto pasa a arrastre.

enum Estado { INACTIVO, PENDIENTE, ARRASTRE, ANULADO }

## Píxeles lógicos que tiene que alejarse el puntero de donde se pulsó para que el
## gesto sea un arrastre.
var umbral: float

var _estado: Estado = Estado.INACTIVO
var _origen: Vector2 = Vector2.ZERO
var _ultima: Vector2 = Vector2.ZERO


func _init(umbral_pixeles: float = 12.0) -> void:
	umbral = umbral_pixeles


## Pulsación en [param posicion]: empieza un gesto que aún puede ser toque.
func empezar(posicion: Vector2) -> void:
	_estado = Estado.PENDIENTE
	_origen = posicion
	_ultima = posicion


## El puntero pasa a [param posicion]. Devuelve el desplazamiento del arrastre que
## hay que aplicar: al superar el umbral, todo lo recorrido desde el origen;
## después, lo recorrido desde el movimiento anterior. Mientras no sea arrastre,
## [constant Vector2.ZERO].
func mover(posicion: Vector2) -> Vector2:
	match _estado:
		Estado.PENDIENTE:
			if posicion.distance_to(_origen) <= umbral:
				return Vector2.ZERO
			_estado = Estado.ARRASTRE
			_ultima = posicion
			return posicion - _origen
		Estado.ARRASTRE:
			var desplazamiento := posicion - _ultima
			_ultima = posicion
			return desplazamiento
	return Vector2.ZERO


## Fin del gesto. Devuelve [code]true[/code] si fue un toque (no llegó a arrastre
## ni se anuló).
func terminar() -> bool:
	var fue_toque := _estado == Estado.PENDIENTE
	_estado = Estado.INACTIVO
	return fue_toque


## El gesto deja de ser toque o arrastre (por ejemplo, empieza un pellizco) hasta
## el próximo [method empezar].
func anular() -> void:
	if _estado != Estado.INACTIVO:
		_estado = Estado.ANULADO


func es_arrastre() -> bool:
	return _estado == Estado.ARRASTRE


func estado() -> Estado:
	return _estado
