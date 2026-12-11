class_name EstadoDesplazamiento
extends EstadoJugador
## Base de andar y correr: sigue la ruta de la orden activa de pie. Al llegar
## pasa a reposo; si la ruta entra bajo un techo bajo, se agacha solo.


func entrar(_anterior: StringName) -> void:
	ctx.cuerpo.fijar_postura_agachada(false)
	ctx.animacion.viajar_a(ControlAnimacionJugador.NODO_LOCOMOCION)


func procesar_fisica(delta: float, intencion: IntencionJugador) -> void:
	if _procesar_ordenes_de_pie(intencion):
		return
	var direccion := _avanzar_por_ruta(delta, _velocidad_maxima())
	ctx.animacion.fijar_mezcla_locomocion(
		ControlAnimacionJugador.mezcla_locomocion(ctx.cuerpo.velocidad_horizontal(), ctx.parametros)
	)
	if not ctx.tiene_orden:
		_transicionar(REPOSO)
		return
	if ctx.techo.hay_techo_bajo_delante(direccion):
		ctx.agachado_voluntario = false
		_transicionar(AGACHADO)


func _velocidad_maxima() -> float:
	return ctx.parametros.velocidad_andar
