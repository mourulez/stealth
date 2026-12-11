extends EstadoJugador
## Ataque: cancela la orden, no se desplaza y golpea hacia donde mira. Al acabar
## vuelve a reposo, o a agachado si venía de ahí.

# HACK: el ataque es un puñetazo (Punch_Jab) porque la versión gratuita de Quaternius
# no trae ataque sigiloso con arma blanca. Cambiar el clip en el generador del árbol
# (herramientas/generar_prototipo.gd) cuando lo haya (Mixamo o versión de pago).

var _tiempo: float = 0.0
var _impacto_hecho: bool = false
var _volver_a: StringName = REPOSO


func entrar(anterior: StringName) -> void:
	_volver_a = AGACHADO if anterior == AGACHADO else REPOSO
	_tiempo = 0.0
	_impacto_hecho = false
	ctx.limpiar_orden()
	ctx.cuerpo.detener()
	ctx.animacion.viajar_a(ControlAnimacionJugador.NODO_ATACAR)


func procesar_fisica(delta: float, _intencion: IntencionJugador) -> void:
	ctx.cuerpo.aplicar_movimiento(Vector3.ZERO, delta)
	_tiempo += delta
	if not _impacto_hecho and _tiempo >= ctx.parametros.momento_impacto:
		_impacto_hecho = true
		ctx.cuerpo.golpear()
	if _tiempo >= ctx.parametros.duracion_ataque:
		_transicionar(_volver_a)
