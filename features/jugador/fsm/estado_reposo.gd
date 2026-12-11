extends EstadoJugador
## De pie y quieto. Toque simple → andar; doble toque → correr; agachar → agachado;
## atacar → atacar.


func entrar(_anterior: StringName) -> void:
	ctx.cuerpo.fijar_postura_agachada(false)
	ctx.animacion.viajar_a(ControlAnimacionJugador.NODO_LOCOMOCION)


func procesar_fisica(delta: float, intencion: IntencionJugador) -> void:
	if _procesar_ordenes_de_pie(intencion):
		return
	ctx.cuerpo.aplicar_movimiento(Vector3.ZERO, delta)
	ctx.animacion.fijar_mezcla_locomocion(
		ControlAnimacionJugador.mezcla_locomocion(ctx.cuerpo.velocidad_horizontal(), ctx.parametros)
	)
